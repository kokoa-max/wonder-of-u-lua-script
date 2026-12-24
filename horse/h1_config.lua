--[[
  HORSE for the Melon Sandbox Lua Chip
  A horse any living can ride, steered with a joystick. It walks, trots, canters and gallops with
  real leg movement, jumps, kicks backwards and rears up to stomp.

  Buttons on the panel:  MOUNT  JUMP  GALLOP  KICK  REAR  RESET     + the MOVE joystick
    MOUNT    the nearest living climbs on (the horse trots over to one that is far away; if there is
             nobody on the map a melon is made). Press again: it gets off.
             A living that touches the horse, or that you drop on its back, climbs on by itself.
    JUMP     a jump (flicking the stick up does the same)
    GALLOP   switches between trotting and galloping speed
    KICK     it bucks and kicks with its back legs: livings behind it are hurt and thrown,
             things behind it are knocked away
    REAR     it rears up on its back legs and stomps down in front of it
    RESET    back to the middle of the screen, healthy again, everything stopped (the rider stays on)
    MOVE     the stick walks it left and right; the further you push, the faster it goes

  How it is built:
    * the horse is drawn with sprite carriers (hidden one-part objects in the save, found by their
      sorting order); there is no ragdoll to break
    * one invisible solid block stands on the floor and carries it: the drawn horse follows it.
      A second one, the size of its trunk, is its solid body: it can be touched, landed on and hurt
    * it does not burn: fire never takes its health, and everything that carries it (these two blocks, the chip, its sensor)
      is felt all the time and cooled at once when it gets hot, so the game's fire cannot burn it away. If the block it
      stands on is lost all the same, another one takes its place on the spot; and if the ground does not hold it, it is
      put back where it last stood
    * the rider is a real living. While it rides, its body parts are held still by the chip and put
      in their place in the saddle every tick, so nothing can shake it off; when it gets off they
      are let go again. It can still be hit and hurt.
    * two hidden Triggers and a look over the map find the livings and the things around it
    * 6 hidden synthesizers make the hoofbeats, the neighing and the hits
    * every call to the game is counted: each tick has a budget, and if the game gets slow the
      effects are cut first (the horse, the rider and your buttons never are)
]]

local CONFIG = {
    -- the horse's shape (metres, facing right; heights are above the floor)
    HORSE_SIZE      = 0.78,             -- everything below scales with this
    -- (your horse picture: head, neck and tail are part of the body piece; each leg is two pieces)
    BODY_SIZE       = { 2.700, 1.625 },
    BODY_Y          = 1.22,             -- the middle of its body (a little low: the legs stand slightly bent, so
                                        -- a planted hoof can stay put while the body passes over it)
    FRONT_AT        = { 0.325, -0.263 },-- the front and back leg joints, from the middle of the body
    HIND_AT         = { -1.000, -0.238 },
    FAR_SHIFT       = 0.12,             -- the far legs are this much further forward
    FAR_SHADE       = 0.62,             -- and this much darker
    -- leg pieces: width, height (metres), and the joint-to-knee / knee-to-hoof lengths
    UPPER_F         = { 0.375, 0.575 }, LOWER_F = { 0.375, 0.500 }, LEN_F = { 0.525, 0.500 },
    UPPER_H         = { 0.375, 0.500 }, LOWER_H = { 0.375, 0.600 }, LEN_H = { 0.450, 0.600 },
    SEAT_AT         = { -0.17, 0.25 },  -- the seat: the dip of its back (from the middle of the body)
    REINS_AT        = { 0.22, 0.47 },   -- where the rider's hands hold on, at the foot of the mane

    -- moving
    WALKER_INPUT    = "walker",
    SPARE_INPUT     = "spare",          -- a second one (of metal) waits far above and takes over at once if the first is lost
    SPARE_BLOCK     = "metal_plate",    -- what the next spare is made of (a name from the game's own list)
    CHIP_INPUT      = "self_chip",      -- the chip itself: it is a thing in the world too, and must not burn
    CHIP_LIES       = 0.13,             -- it lies on the floor (its middle this far above it), but nothing can touch it
    WALKER_SIZE     = { 1.80, 0.40 },   -- the invisible block that carries it (metres)
    FOLLOW          = { 0.25, 0.40 },   -- the drawing glides with the block (sideways, up and down): the share of
                                        -- the difference it takes back in each 1/60 s
    STUCK_HOP       = 4.5,              -- pushed against a small step for half a second it hops over it
    -- its solid body: an invisible block the size of its trunk that follows the drawn body, so things
    -- bump into it, land on its back, and can hurt it
    HULL_INPUT      = "hull",
    HULL_BOX        = { -0.29, -0.02, 2.10, 0.66 },  -- centre (from the middle of the body), width, height
    HULL_EVERY      = 2,                -- it is put in its place every so many ticks
    HULL_BLOCK      = "plastic_plate",  -- what that block is (a new one is made if it is ever destroyed)
    -- one of the game's own Damage Sensors watches that block: its damage, its number of hits, and the sensor itself
    HULL_DAMAGE     = "dmg", HULL_HITS = "hits", HULL_SENSOR = "cnt",
    -- health: hits on its body (or its feet block) hurt it; it bleeds, flinches and flashes red,
    -- limps when badly hurt and falls down at 0 (RESET gets it up again)
    HEALTH          = 800,
    HURT_SCALE      = 1.0,              -- damage to it = damage its blocks take x this
    HIT_IGNORE      = 0.8,              -- less than this is no hit
    HIT_LEAST       = 6,                -- a hit that the game gives no damage for counts as this much
    HIT_TOUCH       = 8,                -- a living or a thing right next to it (its rider too) must hit at least this hard to
                                        -- hurt it: climbing on, leaning on it or being pushed along is no hit...
    HIT_RUN         = 25,               -- ...and this hard while it gallops into them
    HIT_MOST        = 800,              -- one hit never takes more than this
    -- IT DOES NOT BURN: its blocks, the chip and its devices are hidden things of the game, and its fire burns things away.
    -- They are felt in turns; what is hot or burning is put out and cooled at once, and for a while after that again and again
    FIRE_PROOF      = 14,               -- burns of up to this much at a time do not hurt it
    FIRE_HOT        = 25,               -- so many degrees above normal is hot
    FIRE_WATCH      = 2,                -- everything is cooled for this long after the last fire was found
    BODY_TEMP       = 22,               -- (normal, if the game does not say what is)
    -- IT DOES NOT FALL THROUGH THE GROUND: when it falls this far (metres) below the place where it last stood, and out of
    -- the picture, that ground did not hold it: it is put back there on a fresh block (and if it happens again at once, in
    -- the middle of the screen)
    SINK            = 22,
    SINK_BURNT      = 3,                -- ...if its block has just been burning
    HURT_FLASH      = 0.3,              -- seconds it flashes red
    LIMP_BELOW      = 0.3,              -- below this share of its health it limps...
    LIMP_SPEED      = 0.55,             -- ...at this share of its speed
    REGEN           = 2,                -- health it gets back each second while not hurt for 5 s
    SPAWN_OFFSET    = { 0.0, 1.5 },     -- where it appears, from the camera's centre
    FALL_LIMIT      = 120,              -- further than this from the camera: brought back
    TROT_SPEED      = 3.2,              -- metres per second at full stick
    GALLOP_SPEED    = 7.0,              -- the same with GALLOP on
    GALLOP_START    = false,
    ACCEL           = 0.07,             -- how quickly it reaches its speed (0..1 per frame)
    JUMP_SPEED      = 7.0,
    JOY_NAME        = "MOVE",
    JOY_DEAD        = 0.18,
    JOY_JUMP        = 0.75,             -- pushing the stick this far up jumps
    -- the gaits (timings from horse studies: the share of a stride each hoof is on the ground falls
    -- from about 0.62 at the walk to about 0.25 at the gallop). Strides are in the horse's own units
    -- (before HORSE_SIZE); a planted hoof does not slide.
    STRIDE          = { 1.05, 1.55, 1.85, 2.6 },-- walk, trot, canter, gallop
    TROT_FROM       = 1.7,              -- metres per second where the walk becomes a trot,
    CANTER_FROM     = 3.4,              -- the trot a canter
    GALLOP_FROM     = 5.2,              -- and the canter a gallop
    GAIT_BLEND      = 0.35,             -- seconds to blend from one gait into the next
    TURN_TIME       = 0.28,             -- seconds to turn round
    GRAZE_AFTER     = 7,                -- standing still this long, it lowers its head to graze

    -- getting on
    MOUNT_RANGE     = 22.0,             -- MOUNT takes the nearest living this close...
    MOUNT_NEAR      = 2.4,              -- ...the horse first trots over to one further away than this
    CALL_SPEED      = 3.2,              -- (this fast)
    CALL_TIME       = 5.0,              -- and if it is not there after this long, the living leaps on from where it is
    CALL_SEEK       = 1.5,              -- nobody known: the map is looked through for this long, then a melon is made
    CLIMB_TIME      = 0.6,              -- seconds the jump into the saddle takes
    CLIMB_UP        = 0.55,             -- how high over the saddle it goes (metres)
    AUTO_MOUNT      = true,             -- a living dropped on its back climbs on
    AUTO_MOUNT_DIST = 0.75,
    TOUCH_MOUNT     = true,             -- a living that touches it climbs on (not at a canter or a gallop)
    TOUCH_NEAR      = 0.22,             -- its trunk this close to the horse's body counts as touching
    REMOUNT_WAIT    = 2.5,              -- seconds before one that got off can climb on by itself again
    MELON_ALIAS     = "living_melon",   -- a rider the chip makes when it starts
    SPAWN_RIDER     = true,
    RIDER_SPAWN_TRIES = 3,
    RIDER_SPAWN_RETRY = 4,
    RIDER_PARTS_WAIT = 3,               -- a new rider: seconds to wait for all its parts to exist
    -- in the saddle (degrees: 0 = hanging straight down, + = its end swings forward)
    SEAT_UP         = 0.03,             -- its hip joints above the horse's back (metres)
    THIGH           = 52, SHIN = -8, TOES = 2,
    SEAT_LEAN       = 14,               -- how far it leans forward at a full gallop
    RIDE_ALONG      = 0.4,              -- how much of the horse's own tilt its trunk takes (0 = always upright)
    POSTING         = 0.045,            -- it rises and sits with the trot (metres)
    RIDER_STEP      = 1.2,              -- its parts are turned when they are this many degrees off
    PULL_OFF_DIST   = 0.9,              -- drag it this far with your finger and it comes off
    TAP_MOUNT       = true,             -- a short tap on the horse with your finger = MOUNT (while nobody rides)
    -- getting off
    GET_OFF_TIME    = 0.22,             -- it stands up in the saddle...
    GET_OFF_THROW   = { 2.4, 2.8 },     -- ...and hops down behind the horse
    LEGS_BACK       = 0.35,             -- its legs pass through things until then
    -- the draw order while it rides: its near leg, near arm and pelvis go in front of the horse's body. All its other
    -- parts keep their own order (its far arm and leg are behind the horse by themselves)
    RIDER_ORDER     = { LowerBody = 24112, FootF = 24120, LowerLegF = 24121, LegF = 24122, ArmF = 24126, HandF = 24127 },
    -- a living's own measures, from the game's saves (metres; every living has the same skeleton): the middle of its
    -- pelvis, belly and chest above its hip joint, the joints between them, neck, head and shoulder, limb lengths
    BODY = { pelvis = 0.072, j1 = 0.160, belly = 0.248, j2 = 0.336, chest = 0.424, neck = 0.523, head = 0.622, shoulder = 0.473,
             arm = 0.258, fore = 0.258, thigh = 0.260, shin = 0.260, foot = { 0.030, -0.030 }, stand = 0.61 },

    -- KICK (both back legs, behind it)
    KICK_TIME       = 0.75,
    KICK_HIT        = 0.28,             -- when the hooves land, in seconds
    KICK_DAMAGE     = 60,               -- to its trunk (half of it to its head)
    KICK_THROW      = { 15, 7 },
    KICK_BOX        = { -2.05, 0.85, 0.85, 0.75 },   -- centre (from the floor under its middle) and half sizes
    KICK_COOLDOWN   = 1.0,
    OBJ_THROW       = { 11, 6 },        -- what objects get
    OBJ_MAX_SIZE    = 5.0,              -- bigger things (the ground, walls) are never moved
    -- REAR (up on its back legs, then a stomp in front)
    REAR_TIME       = 1.35,
    REAR_UP         = 0.45,             -- seconds to rise
    REAR_DOWN       = 1.0,              -- when the front hooves come down
    REAR_ANGLE      = 42,
    STOMP_DAMAGE    = 45,
    STOMP_THROW     = { 9, -4 },
    STOMP_BOX       = { 1.75, 0.55, 0.85, 0.85 },
    REAR_COOLDOWN   = 1.5,
    -- TRAMPLE (running into things at a gallop)
    TRAMPLE_SPEED   = 4.5,
    TRAMPLE_DAMAGE  = 12,
    TRAMPLE_THROW   = { 8, 6 },
    TRAMPLE_BOX     = { 1.65, 0.9, 0.45, 0.9 },

    -- blood
    BLOOD_ON        = true,
    BLOOD_SIZE      = 0.5,
    BLOOD_LIFE      = 0.6,
    BLOOD_GROW      = 0.6,
    BLOOD_SPEED     = { 0.6, 2.4 },
    BOLT_COL        = { 1.0, 0.95, 0.85 },    -- the colour of hit flashes
    RED             = { 1.0, 0.3, 0.25 },

    -- tracking
    TRIG_LIVING     = { 44, 18 },
    TRIG_ALL        = { 12, 8 },
    TRIG_WIGGLE     = 0.04,             -- the triggers are always moved this far back and forth (they notice who comes
                                        -- in as they are moved)
    SCAN_EVERY      = 0.25,
    TRIG_LIST_MAX   = 200,
    KEEP_FAR        = 45,               -- a living once found is followed until it is this far away, or gone
    MAP_EVERY       = 3,                -- while it knows of no living, the whole map is looked through this often
    WHOLE_PARTS     = 4,                -- fewer parts than this = a loose piece of a body: that cannot ride
    MAX_ROOTS       = 12,
    MAX_OBJS        = 12,
    MAX_PARTS       = 24,
    BODY_WORDS      = { "head", "body", "arm", "leg", "hand", "foot", "torso", "neck" },
    LIVING_MIN_PARTS = 3,
    NOT_LIVING_KEYWORDS = { "chip", "trigger", "synth", "controller", "lamp", "sensor", "broom", "roach" },
    NEVER_TOUCH     = { "ground", "floor", "terrain", "map", "wall", "chip", "lua", "trigger", "synth",
                        "controller", "sensor", "lamp", "button", "wire", "pad" },

    -- the load on the game
    TICKS           = 60,               -- ticks a second (the chip's own setting: this only tells the script)
    CALL_BUDGET     = 90,               -- game calls a tick: effects only use what the horse and the rider leave
    GOVERNOR        = true, GOVERNOR_STEP = 0.18, GOVERNOR_STEPS = 3,
    SEND_POS        = 0.004, SEND_ANG = 0.3, SEND_SCALE = 0.05, SEND_ALPHA = 0.07,
    COLOR_AGAIN     = 4,                -- a colour that does not change is sent again this often (seconds)
    PARK_HIDDEN     = true, PARK_UP = 45,   -- hidden pictures wait up there, out of the triggers' boxes

    -- buttons (the names on the panel)
    PAD_INPUT       = "pad",
    BUTTON_NAMES = { mount = "MOUNT", jump = "JUMP", gallop = "GALLOP", kick = "KICK", rear = "REAR", reset = "RESET" },
    BUTTON_ORDER = { "mount", "jump", "gallop", "kick", "rear", "reset" },

    -- sound: 6 hidden synthesizers
    SOUND_ON        = true,
    SOUND_VOLUME    = 1.0,
    NOTE_MIN        = 0.05,
    SYNTH_INPUTS = { "synth", "synth2", "synth3", "synth4", "synth5", "synth6" },
    WAVE = { sine = 0, square = 1, triangle = 2, noise = 3 },
    -- { seconds, wave, start pitch, pitch change per second, lowest, highest, wobble, wobble speed,
    --   volume, fade-in seconds, hold seconds, fade-out seconds }      (pitch: A4 = 1)
    CUES_ON = true,
    CUE = {
        clop     = { 0.09, "triangle", 1.30, -6.0,  0.50, 1.40, 0,    0,  80, 0.002, 0.015, 0.07 },
        clop2    = { 0.07, "noise",    2.20, -8.0,  0.80, 2.40, 0,    0,  45, 0.002, 0.01,  0.05 },
        neigh    = { 1.05, "square",   1.70, -0.70, 0.80, 1.90, 0.16, 17, 72, 0.04,  0.55, 0.40 },
        neigh2   = { 0.90, "triangle", 2.40, -1.00, 1.20, 2.60, 0.22, 19, 64, 0.04,  0.45, 0.35 },
        snort    = { 0.32, "noise",    0.55, -0.60, 0.30, 0.60, 0.05, 25, 70, 0.01,  0.10, 0.20 },
        thud     = { 0.35, "sine",     0.30, -0.45, 0.08, 0.34, 0,    0,  95, 0.005, 0.08, 0.25 },
        smash    = { 0.34, "triangle", 0.22, -0.52, 0.07, 0.28, 0,    0,  92, 0.008, 0.09, 0.24 },
        crack    = { 0.26, "triangle", 0.72, -1.85, 0.14, 0.78, 0,    0,  88, 0.008, 0.06, 0.19 },
        whoosh   = { 0.30, "triangle", 0.40, 1.40,  0.30, 0.80, 0,    0,  70, 0.02,  0.08, 0.18 },
        hurt     = { 0.30, "sine",     0.54, -0.92, 0.16, 0.66, 0,    0,  80, 0.008, 0.07, 0.22 },
        boing    = { 0.30, "sine",     0.45, 1.60,  0.40, 1.00, 0,    0,  70, 0.01,  0.10, 0.18 },
    },
    CUE_JITTER   = 0.08,
    CUE_HOOF     = { "clop", "clop2" },
    CUE_NEIGH    = { "neigh", "neigh2" },
    CUE_SNORT    = { "snort" },
    CUE_JUMP     = { "boing", "whoosh" },
    CUE_LAND     = { "thud", "clop2" },
    CUE_KICK     = { "snort", "whoosh" },
    CUE_HIT      = { "smash", "crack", "hurt" },
    CUE_STOMP    = { "thud", "smash" },
    CUE_MOUNT    = { "snort", "clop" },

    -- sprite carriers in the save, found by their sorting order (orders step by 10)
    -- the far legs, tail and neck behind the body, the near legs in front, then the effects
    ORD_HLOWB = 24000, ORD_HUPB = 24010, ORD_FLOWB = 24020, ORD_FUPB = 24030,
    ORD_BODY = 24060,
    ORD_HLOWF = 24070, ORD_HUPF = 24080, ORD_FLOWF = 24090, ORD_FUPF = 24100,
    ORD_DUST = 24500, N_DUST = 10,
    ORD_RING = 24700, N_RING = 3,
    ORD_SPARK = 24800, N_SPARK = 5,
    ORD_BLOOD1 = 25200, N_BLOOD1 = 3, ORD_BLOOD2 = 25300, N_BLOOD2 = 3,
    ORD_BLOOD3 = 25400, N_BLOOD3 = 3, ORD_BLOOD4 = 25500, N_BLOOD4 = 3,
    TEX_PX = { body = { 432, 260 },
               fupF = { 60, 92 }, fupB = { 60, 92 }, hupF = { 60, 80 }, hupB = { 60, 80 },
               flowF = { 60, 80 }, flowB = { 60, 80 }, hlowF = { 60, 96 }, hlowB = { 60, 96 },
               ring = { 128, 128 }, dust = { 48, 40 }, spark = { 48, 48 },
               blood1 = { 77, 77 }, blood2 = { 77, 79 }, blood3 = { 87, 78 }, blood4 = { 77, 89 } },
    CARRIER_SCAN_PER_TICK = 12,

    EXPOSE_STATE = false,
}
