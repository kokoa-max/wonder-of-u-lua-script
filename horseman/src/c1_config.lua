--[[
  HEADLESS HORSEMEN for Melon Sandbox, built from your 12 pictures

  One hidden block carries the horse along the floor; the horse and its rider are drawn from your
  pictures on a skeleton around it (your full picture is the rest pose, matched pixel for pixel), so
  nothing is a ragdoll and nothing can come apart.

  HIS HEALTH: 500 (HEALTH). Hidden solid blocks sit over the horse's body, its neck and the rider, and each has one of
  the game's own Damage Sensors on it: bullets, blades and blasts that hit them take his health. BLUNT ATTACKS do too: he
  feels what bumps into him, and how fast it came at him and how heavy it is says how much it hurts: fists, kicks, bats,
  hammers, thrown and falling things, a car (HURT_BLUNT, BLUNT_DAMAGE). A melon that only leans on him, or that the horse
  pushes along, does not hurt him (BLUNT_SPEED). Each hit turns him and the horse red for a moment and makes them bleed
  from where they were hit; the less health is left, the more he bleeds. At 0 the horse breaks down under him and he falls
  with it: the sword flies out of his hand and sticks in the ground, the fire burns low, his army crumbles, and a pool of
  blood spreads under them. He stays down until you press any button (REVIVE_AFTER seconds later): then they rise again
  with full health.

  HE DOES NOT BURN: fire never takes his health, and everything that carries him (the hidden blocks, the chip, its devices)
  is felt all the time and cooled at once when it gets hot, so the game's fire cannot burn it away. If the block he stands
  on is lost all the same, another one takes its place on the spot; and if the ground does not hold him, he is put back
  where he last stood (SINK).

  ALIVE ON ITS OWN: breathing, the horse's tail swishes, its head looks about, it paws the ground and
  snorts red smoke; the rider's flame head flickers and flares, the cape sways. The cape, the tail, the
  flames and the rider's feet all move with physics (they lag, bounce and stream in the wind).
  The horse bleeds as it goes (blood drips, red hoofprints) and red smoke rolls off it; at a gallop the
  smoke is a big cloud behind it. The burning hand leaves a trail of fire (bigger when it runs), and a
  few little flames come out of the head, mostly off its tail. The head glows and gives a little warm light. Whatever
  the head or the hand touches catches fire.

  YOUR PANEL (comes with the save):
    joystick  walk / trot (how far you push = how fast); flick it up to jump
    RUN       gallop on/off
    JUMP      jump
    SCREAM    the horse rears and screams: every living near it is knocked back, then hangs limp in the air in
              a trance, a red spiral over its head, until it drops again (TRANCE_TIME)
    CHAIN     the rider lassoes the nearest living with the chain in his far hand, hauls it up in front
              of the horse and cuts it with the sword (drawn at once if it is in the scabbard), then the
              last cut flings it off the chain. A living further away (up to CHAIN_SEEK): he rides at it
              first. Nobody around: he still throws the chain out in front and reels it back in.
    SWORD     draw / put away the sword (STAB, FLAMES and ARMY need it in his hand). He holds it by the
              handle, blade up and 45 degrees forward (SWORD_READY, SWORD_READY_ANGLE)
    STAB      ONE HUGE SLASH: he raises the sword, its flame grows into a giant blade, and one swing cuts
              everything in its arc; the cut flies on as a giant crescent that cuts all in its path
              (real Energy Sabers go through what it cuts). Rides closer first if the living is far.
    FLAMES    a barrage of burning slashes: big waves of fire fly out and set everything alight
    ARMY      raises the sword: the earth bursts open and skeletons climb out, one after another (as the
              white-haired skeleton, whose hair then burns away), ARMY_COUNT at a time; when one crumbles the
              next climbs out, until ARMY_TOTAL have come. They share out the livings between them, run, flank
              and surround them, leap in and cut with their bone blades: real Energy Sabers go through the
              living, and every cut bites. They eat it limb by limb until nothing is left, then small loose
              things too; with nothing left to eat they guard the Horseman.
    CHARGE    the horse lowers its head and charges, ramming anything in front of it. Then it OVERCHARGES: it rears
              up and burns like the sun for SUN_TIME (10) seconds. In that form it leaves a trail of fire on the
              ground as it goes, and CHARGE is instant: he is at the other end at once (the way the joystick points,
              else through the nearest living), only one great line of fire is left, and all on his way burns. Flames
              stream off all of its body: head, mane, back, belly, tail and legs. When the time is up it is the
              dark horse again; the next charge overcharges it anew.
    AUTO      let it hunt on its own (on/off). Using the joystick or a button takes control back.

  SOUND: everything he does burns, and sounds like it: the roar of a fire, its crackle, the rush of flame behind the
  sword, the hiss of embers (made on 6 hidden synthesizers with their noise wave).

  LIGHT ON THE GAME: the chip runs 30 times a second, draws everything with 130 pictures, and asks the
  game for a limited number of things in each tick (CALL_BUDGET). Making more pictures, a faster chip or
  a bigger budget brings the game's MEMORY OVERLOAD warning back.

  Settings are below. Distances in metres unless they say pixels, times in seconds, angles in degrees.
]]
local CONFIG = {
    NAME            = "Headless Horsemen",

    -- SIZE: metres per picture pixel (the horse is 121 pixels long: 0.02 makes it 2.4 m)
    PX              = 0.02,
    SPAWN_OFFSET    = { 0.0, 1.5 },
    FALL_LIMIT      = 400,

    -- THE WALKER: the hidden block under the hooves that carries everything (gravity on, never turns)
    WALKER_INPUT    = "walker",
    SPARE_INPUT     = "spare",          -- a second one (of metal) waits far above and takes over at once if the first is lost
    CHIP_INPUT      = "self_chip",      -- the chip itself: it is a thing in the world too, and must not burn
    LAMP_INPUT      = "lamp",
    WALKER_SIZE     = { 1.30, 0.28 },
    STUCK_HOP       = 5.0,

    -- YOUR HORSE PICTURE, in its own pixels (x right, y down); everything else is measured from the
    -- point on the floor under the middle of the horse (CX, GROUND)
    CX              = 60, GROUND = 109,
    -- the pieces cut from it: each with the pixel in its picture that goes on its joint
    BODY_AT         = { 42.5, 18.5 },   -- h_body: its centre...
    BODY_POS        = { 0.5, 59.5 },    -- ...sits here (pixels from the floor under the middle, y up)
    NECK_PIVOT      = { 4, 36 },  NECK_POS = { 30, 59 },       -- h_neck turns about the base of the neck
    TAIL_PIVOT      = { 4.5, 2 }, TAIL_POS = { -40.5, 60 },    -- h_tail hangs from the rump
    FRONT_AT        = { 31.5, 44 },     -- the front legs' top joint (elbow)
    HIND_AT         = { -27, 49 },      -- the hind legs' top joint (stifle)
    FAR_SHIFT       = 3,                -- the far legs are this many pixels further forward
    FAR_SHADE       = 0.58,             -- and this much darker
    FAR_BRIGHT      = 3.75,             -- (their own pictures are this much brighter than the near legs', and are
                                        -- tinted back to the same look: so they can glow too when it burns)
    -- leg pieces: a = the top joint, b = the bottom joint, in each picture's pixels
    LEG = {
        fup  = { a = { 6.5, 3 }, b = { 5.5, 22 } },  flow = { a = { 5.5, 1 }, b = { 9, 26 } },
        hup  = { a = { 12, 3 },  b = { 5.5, 24 } },  hlow = { a = { 5.5, 1 }, b = { 5.5, 29 } },
    },
    MUZZLE          = { 75, 71 },       -- where the nostrils are (red smoke when it snorts)
    EYE             = { 64.4, 84.4 },

    -- THE RIDER (pixels in the same frame; your full picture is the rest pose)
    HIP             = { 0, 68 },        -- the seat: the whole upper body leans about it
    SHOULDER        = { 5, 94 },
    NECK_TOP        = { 9, 105 },       -- the flame head stands here
    CAPE_TOP        = { -4, 88 },
    TRUNK_POS       = { 5.5, 90.5 },    -- the middle of the upper-body picture (torso, middle and waist)
    HEAD_AT         = { 146, 90 },      -- the flame picture's root (on the neck)
    HEAD_SCALE      = 0.32,             -- the flame head's size (1 = the picture's own size)
    HEAD_FLAMES     = { { 128, 49 }, { 52, 37 } },   -- a few little flames come out of the head along this line of the picture: from
                                        -- the back of its crown to far out on its tail, most of them near the tail's end
    HEAD_FIRE       = 2.8,              -- the middle of its fire, this far above the neck (what that touches burns)
    -- THE LIGHT OF HIS HEAD: a soft warm glow round the flame, and the game's own lamp, hidden in it, that lights up
    -- what is near him (you see that one best in the dark)
    HEAD_GLOW       = 0.25,             -- how strong the glow is (0 = none .. 1)   [before round 12: 0.5]
    HEAD_GLOW_SIZE  = 1.5,              -- and how big (metres across)
    HEAD_GLOW_AT    = { 142, 58 },      -- its middle (a point of the flame's picture)
    HEAD_LIGHT      = 0.25,             -- how bright the lamp is (0 = switched off .. 1)   [before round 12: 0.6]. Brightness and
    HEAD_LIGHT_COLOR = { 1, 0.6, 0.26 },   -- colour are stored in the save: changes to them count when the save is built (0 always)
    HEAD_LIGHT_SHAKE = 0.05,            -- the light trembles like a fire (metres)
    -- bones: a = the joint it hangs from, b = the joint at its other end (picture pixels)
    BONE = {
        thigh = { a = { 3, 4 },  b = { 19, 15 } },  shin = { a = { 17, 5 }, b = { 6, 35 } },
        foot  = { a = { 7, 0 },  b = { 13, 13 } },
        uarm  = { a = { 7, 5 },  b = { 15, 21 } },  fore = { a = { 2, 10 }, b = { 19, 5 } },
        hand  = { a = { 0, 14 }, b = { 6, 9 } },
        farleg = { a = { 18, 5 }, b = { 7, 35 } },       -- the far shin and foot in one picture
        fararm = { a = { 2, 19 }, b = { 19, 14 } },      -- the far forearm and hand in one picture
        cape1 = { a = { 17, 1 }, b = { 11, 27 } },  cape2 = { a = { 22, 1 }, b = { 15, 27 } },
        cape3 = { a = { 15, 1 }, b = { 22, 26 } },
        sword = { a = { 52, 161 }, b = { 52, 17 } },     -- the grip (on the handle, under the guard), the tip
        scabbard = { a = { 4, 1 }, b = { 4, 47 } },
    },
    FAR_ARM_SHIFT   = { -3, 1 },        -- the far shoulder, from the near one
    FAR_LEG_SHIFT   = { 2, 0 },
    BACK_SHADE      = 0.55,             -- the rider's far arm and leg are this much darker (the far forearm's
                                        -- picture is already this dark, its burning hand is not)

    -- MOVING
    WALK_SPEED      = 1.6,              -- m/s at full stick (RUN off): a walk going into a trot
    TROT_SPEED      = 3.4,
    GALLOP_SPEED    = 7.5,              -- with RUN on
    ACCEL           = 0.08,             -- how quickly it reaches its speed (0..1 per frame)
    TURN_TIME       = 0.32,
    JUMP_SPEED      = 6.0, JUMP_COOLDOWN = 0.7,
    JOY_NAME        = "MOVE", JOY_DEAD = 0.18, JOY_UP = 0.75,
    -- the gaits (from studies of real horses): stride in metres; above these speeds it trots,
    -- canters, gallops
    STRIDE          = { 0.95, 1.40, 1.70, 2.40 },
    TROT_FROM       = 1.7, CANTER_FROM = 3.6, GALLOP_FROM = 5.4,
    GAIT_BLEND      = 0.35,
    LEAN_GAIT       = { 2, 5, 9, 16 },  -- the rider leans forward this much at each gait
    WANDER_SPEED    = 1.2,

    -- PHYSICS of the loose things. The cape and the tail are ropes: gravity hangs them, the air they
    -- move through drags them back (so they stream out behind at speed), a weak spring keeps their shape
    CAPE_STIFF      = 30,               -- how strongly the cape keeps its drawn shape
    CAPE_DRAG       = 0.05,             -- air drag (0..1 per step): more = streams out further behind
    CAPE_FLUTTER    = 5.0,              -- flapping at a gallop
    TAIL_STIFF      = 26, TAIL_DRAG = 0.06,
    TAIL_SWISH      = 14,               -- how hard it swishes its tail now and then
    FEET_STIFF      = 40, FEET_DAMP = 6.0, FEET_BOUNCE = 0.9,   -- the rider's dangling feet
    SEAT_STIFF      = 55, SEAT_DAMP = 9.0, SEAT_BOUNCE = 0.55,  -- the rider bounces in the saddle

    -- FIRE: the head and the hand burn and leave a trail
    FIRE_HEAD_RATE  = { 3, 4 },         -- little flames out of his head per second, at a stand / at a gallop (0, 0 = none)
    FIRE_HEAD_SIZE  = 0.75,             -- ...and their size (1 = as big as FIRE_SIZE)
    FIRE_HAND_RATE  = { 2.5, 3.5 },     -- ...and off his burning hand
    FIRE_SIZE       = { 0.26, 0.50 },   -- metres, at a stand / at a gallop
    FIRE_LIFE       = 0.70,
    FIRE_RISE       = 1.3,
    FIRE_IGNITE     = true,             -- the fire trail sets alight what it touches
    FIRE_IGNITE_R   = 0.7,
    FLAME_STRETCH   = 0.55,             -- the flame head stretches back this much more at a gallop

    -- BLOOD AND RED SMOKE behind the horse
    BLOOD_TRAIL     = true,
    DRIP_RATE       = { 1.0, 2.5 },     -- drops a second, standing / galloping
    PRINT_LIFE      = 7,                -- red hoofprints stay this long
    PRINT_GAP       = 0.45,             -- at most one new print this often
    SMOKE_RATE      = { 2.0, 3.4 },     -- puffs a second, standing / galloping
    SMOKE_SIZE      = { 1.4, 3.6 },
    SMOKE_LIFE      = { 1.8, 1.8 },
    SMOKE_COL       = { 1, 1, 1 },      -- tint over the smoke pictures (1, 1, 1 = their own red)
    SMOKE_ALPHA     = 1.0,              -- how strong a fresh puff is (the pictures are see-through already)
    FLAME_DIR       = { fire = 160, fire2 = 146 },   -- the way each flame picture points (degrees, 0 = right,
                                        -- 90 = up): each tongue is turned to stream the way the air pushes it
    BLOOD_SIZE      = 0.13,

    -- IDLE (when it stands still)
    IDLE_EVERY      = { 4.5, 8 },       -- seconds between idle moves
    IDLE_MOVES      = { "paw", "snort", "flare", "look", "shift" },

    -- SCREAM: rears and screams; livings near it are knocked back and hang in the air in a trance
    SCREAM_TIME     = 1.9, SCREAM_UP = 0.4, SCREAM_DOWN = 1.45,
    SCREAM_RANGE    = 11,               -- every living this close falls into a trance
    SCREAM_THROW    = { 3.2, 3.4 },     -- the scream knocks a living back and up, this fast (m/s)...
    TRANCE_TIME     = 6.5,              -- ...then it hangs in the trance for this long
    TRANCE_LIFT     = 0.42,             -- this high above where it stood (metres)
    TRANCE_PULL     = 9, TRANCE_SPEED = 9,      -- how hard it is kept there, and at most how fast it is moved (m/s)
    TRANCE_SWAY     = 0.18,
    TRANCE_MAX      = 4,                -- livings in a trance at once
    RING_GAP        = 0.36,             -- a new red ring leaves its mouth this often
    SCREAM_COOLDOWN = 3,

    -- CHAIN: caught in the chain, hauled up in front of the horse, cut by the sword, flung off
    CHAIN_RANGE     = 12,               -- how far the chain flies
    CHAIN_SEEK      = 30,               -- the CHAIN button looks this far for a living; one further away
                                        -- than the chain flies is ridden at first
    CHAIN_CHASE     = 3.0,              -- at most this many seconds of riding at it, then he throws anyway
    CHAIN_REEL      = 0.4,              -- with nobody caught, the chain is reeled back in this fast
    CHAIN_THROW     = 0.32,             -- seconds for the chain to fly out
    CHAIN_PULL      = 0.55,             -- hauling it up in front of the horse
    CHAIN_HOLD      = { 2.3, 1.75 },    -- where it is held for the cuts: metres in front of the horse's
                                        -- middle, and above the floor (its chest)
    CHAIN_LINK      = 0.17,             -- metres from one link to the next (each chain picture has CHAIN_PIC
    CHAIN_PIC       = 12,               -- links; as many pictures are used as the length needs, then stretched)
    CHAIN_WIDTH     = 0.10,
    CHAIN_DAMAGE    = 8,                -- when the chain bites
    CHAIN_CUTS      = 3,                -- sword cuts while it hangs in the chain (the last flings it off)
    CHAIN_CUT_TIME  = 0.47,             -- seconds for each cut: winding up, the stroke, the follow-through
    CHAIN_CUT_DAMAGE = 50,
    CHAIN_FLING     = { 19, 9 },        -- the last cut throws it this hard (forward, up)
    -- HOW HARD HE SWINGS. The sword is wound up far behind him, comes over in a tenth of a second, and goes on past
    -- where it aimed. The rider throws his whole body into it and the horse dips under each blow; where it bites,
    -- everything stops dead for a moment, and an arc of fire hangs in the air where the blade went
    SWING_WINDUP    = 0.44,             -- this part of a stroke's time is the wind-up (to further back than it starts)...
    SWING_TIME      = 0.20,             -- ...and this part the stroke itself (less = faster)
    SWING_LEAN      = { -18, 26 },      -- the rider leans back as he winds up, and throws himself forward with it
    SWING_DIP       = 7,                -- the horse is pushed down by a stroke this hard (degrees)
    SWING_STOP      = { 0.055, 0.11 },  -- the dead stop where it bites: a cut / the last cut and the great slash
    SWING_SHAKE     = { 0.13, 0.26 },   -- how hard the ground shakes with it (a cut / the last cut, the great slash)
    SWING_ARC       = 1.0,              -- the arc of fire along a stroke: its size (0 = none)
    CHAIN_COOLDOWN  = 1.5,

    -- SWORD
    SWORD_DRAW      = 0.55,
    SWORD_LEN       = 1.6,              -- metres from the grip to the tip (the picture is scaled to this)
    -- how he holds it when he is ready: the fist this far from his shoulder (pixels: forward, up), the
    -- blade at this angle (0 = down, 90 = straight ahead, 180 = straight up; 135 = up, tilted 45 forward)
    SWORD_READY     = { 20.5, -17 }, SWORD_READY_ANGLE = 135, SWORD_SWAY = 1.5,
    SWORD_GUARD     = 138,              -- row of the sword picture where the blade meets the guard: in the
                                        -- scabbard the guard rests on its mouth and the whole blade is inside
    SCABBARD_ANGLE  = -46,              -- how the scabbard hangs (0 = straight down, minus = sloping back)
    SCABBARD_WIDTH  = 0.8,              -- its picture's width is scaled by this (its length fits the blade)
    -- the flame blade: the fire picture grows out of the sword's tip in the big swings
    FLAME_BLADE     = { 1.6, 3.8 },     -- metres beyond the tip: in the FLAMES slashes / in the STAB swing
    FLAME_BLADE_WIDTH = 0.34,           -- its width, as a part of its length
    -- FIRE BEHIND THE SWORD: two pictures of flames along the back of the blade, each licking in its own rhythm.
    -- They rise off the blade when it is still, stream back when he rides, and trail behind it in every swing
    SWORD_FIRE      = { 0.75, 2.0 },    -- how long the flames are: at a stand / at most (1 = as in the picture)
    SWORD_FIRE_AT   = { 62.5, 14, 107 },-- in the picture: the blade's line (from the left), its tip and its guard (from the top)
    -- FIRE FROM THE HORSE'S EYE: it rises when the horse stands and streams back as it runs
    EYE_FIRE        = { 0.42, 0.95 },   -- metres long: at a stand / at a gallop
    EYE_FIRE_HIGH   = { 0.17, 0.15 },   -- and high
    EYE_FIRE_RISE   = { 34, 9 },        -- and how steeply it goes up (degrees)
    EYE_FIRE_AT     = { 41, 12.8 },     -- in the picture: the end that sits on the eye
    -- STAB: ONE HUGE SLASH that cuts everything in its arc, then flies on as a giant crescent
    STAB_RANGE      = 9,                -- a living further than this is ridden at first...
    STAB_SEEK       = 18,
    STAB_CHASE      = 2.4,              -- ...for up to this long
    STAB_TIMES      = { 0.64, 0.14, 0.60 },   -- raising the sword, the swing, the follow-through
    STAB_ARC        = { 236, 20 },      -- the swing, from far behind his head (236) down to the front (20)
    STAB_DAMAGE     = 110,              -- to each living the flame blade cuts in its arc (and half to its trunk)
    STAB_PUSH       = 14,
    STAB_WAVE_SIZE  = { 6.5, 9.5 },     -- the crescent: metres tall as it leaves / at the end of its flight
    STAB_WAVE_SPEED = 14,
    STAB_WAVE_RANGE = 26,
    STAB_WAVE_DAMAGE = 60,
    STAB_COOLDOWN   = 2.0,
    -- FLAMES: a barrage of burning slashes
    FLAME_SLASHES   = 8,
    FLAME_TIME      = 2.9,
    WAVE_SPEED      = 14,
    WAVE_RANGE      = 14,
    WAVE_SIZE       = { 3.6, 6.4 },     -- metres tall: when it leaves the sword / at the end of its flight
    WAVE_DAMAGE     = 24,
    WAVE_PUSH       = 7,
    WAVE_FLAMES     = 0.16,             -- a big flame is left behind it this often (seconds)
    FLAMES_COOLDOWN = 1.2,
    -- ARMY: skeletons climb out of the ground and hunt the livings
    ARMY_COUNT      = 3,                -- this many skeletons at once...
    ARMY_TOTAL      = 6,                -- ...and this many in all: when one crumbles the next climbs out
    ARMY_RAISE      = 0.7,              -- the sword goes up
    MOUND_WIDTH     = 1.15,             -- metres: the broken earth each one climbs out of
    MOUND_TIME      = 0.28,             -- it sinks back into the ground in this many seconds, as the climb ends
    ARMY_RISE       = 1.45,             -- each one climbing out (one after another): white-haired, then its hair burns away
    ARMY_SPREAD     = { 1.8, 5.5 },     -- metres in front of the horse where they come up...
    ARMY_TRAP       = { 1.3, 2.0 },     -- ...and some come up right behind the livings near it, to trap them
    SKEL_LIFE       = 24,               -- seconds before they crumble
    SKEL_HEIGHT     = 1.55,
    SKEL_WALK       = 1.4,              -- m/s when close (stalking)...
    SKEL_RUN        = 3.4,              -- ...and running when far
    SKEL_SEEK       = 18,               -- how far they look for livings
    SKEL_REACH      = 0.95,             -- they cut from this close (metres between it and the living)
    SKEL_DAMAGE     = 15,
    -- they really hurt and really eat: with a cut, a real Energy Saber goes through the living (at most one every
    -- SKEL_SABER seconds for the whole army), and every cut bites: SKEL_BITE of a limb rots dark; at 1 it is gone.
    -- They eat a body limb by limb until nothing is left, then small loose things if nobody is near.
    SKEL_SABER      = 0.55,
    SKEL_BITE       = 0.9,
    SKEL_EAT_THINGS = true, SKEL_THING_SIZE = 1.0,      -- things up to this big (metres from the middle to the edge)
    ROT_TINT        = { 0.30, 0.20, 0.14 },
    SKEL_CUT_GAP    = { 0.40, 0.75 },   -- seconds between its cuts
    SKEL_LEAP       = { 1.6, 3.6 },     -- it leaps in at a living this far away...
    SKEL_LEAP_GAP   = 2.5,              -- ...at most this often, and over it to its far side to surround it
    SKEL_SHARE      = 3,                -- choosing its living: every skeleton already on one counts as
                                        -- this many metres further (so they share them out)
    SKEL_SPACE      = 0.55,             -- two on the same side of a living keep this far apart
    OBJ_MAX_SIZE    = 3.5,              -- bigger things (walls, the ground) are never pushed
    ARMY_COOLDOWN   = 10,
    -- CHARGE: the horse rams everything in front of it
    CHARGE_SPEED    = 12,
    CHARGE_TIME     = 1.9,
    CHARGE_RUNUP    = 0.3,
    CHARGE_DAMAGE   = 45,
    CHARGE_THROW    = { 14, 9 },
    CHARGE_OBJ      = { 12, 6 },
    CHARGE_COOLDOWN = 2,

    -- THE SUN FORM: after a charge the horse overcharges and burns like the sun. As it goes it leaves a trail of fire
    -- on the ground, and CHARGE is instant: he is at the other end at once, only one great line of fire is left behind
    SUN_FORM        = true,
    SUN_TIME        = 10,               -- the form lasts this many seconds
    SUN_UP          = 0.8,              -- overcharging: it rears up and catches fire
    SUN_BACK        = 0.6,              -- burning down to the dark horse again
    SUN_LOW         = 1.5,              -- in the last seconds of the form it glows lower and lower
    SUN_BLAST       = 2.6, SUN_BLAST_DAMAGE = 20,     -- the burst as it overcharges: how far, how hard
    SUN_FAR         = { 1.0, 0.47, 0.12 },            -- the glow of its far legs
    SUN_FLAMES      = { 1.2, 2.0 },     -- loose flames torn off it a second: at a stand / at a gallop
    -- THE COAT OF FIRE: flames that stream off all of the burning horse. Its body and its neck and head have two pictures
    -- of flames each, that lick in turn (each grows outward and back, and fades as the other takes over); its tail and
    -- each of its legs have one that flickers. The faster it runs, the further back they stream
    COAT_LICKS      = { 1.7, 2.7 },     -- licks a second: at a stand / at a gallop
    COAT_GROW       = { 0.93, 1.12 },   -- the size of a lick as it starts / as it ends
    COAT_SLIDE      = { 4, 5, 9 },      -- a lick slides this far (pixels): back, up, and further back at a gallop
    COAT_STRENGTH   = 0.95,             -- how strong the flames are (0..1)
    COAT_FAR        = { 0.86, 0.62, 0.50 },           -- the flames of its far legs are this much darker
    -- the fire trail
    SUN_TRAIL_GAP   = { 1.1, 2.3 },     -- metres from one streak of fire to the next: at a walk / at a gallop
    SUN_TRAIL_LEN   = { 2.0, 3.3 },     -- how long each one is
    SUN_TRAIL_HIGH  = 0.85,             -- how high (1 = as in your picture)
    SUN_TRAIL_LIFE  = 3.5,              -- it burns this long (less at a gallop: there are only so many pictures)
    SUN_TRAIL_DAMAGE = 5,               -- a living standing in it catches fire, and loses this much twice a second
    -- the instant charge
    SUN_DASH        = 9,                -- metres, if there is nobody in his way
    SUN_DASH_PAST   = 2.5,              -- through a living: he comes out this far behind it...
    SUN_DASH_MIN    = 4, SUN_DASH_MAX = 13,           -- ...but goes at least / at most this far
    SUN_DASH_SPEED  = 7,                -- how fast he slides out of it
    SUN_DASH_DAMAGE = 60,
    SUN_DASH_THROW  = { 9, 8 },         -- who was in the way is thrown this hard (along, up)
    -- ...it leaves ONE great line of fire (your picture), from where he was to where he comes out
    SUN_LINE_PAST   = { 1.2, 1.2 },     -- it begins this far (metres) behind his start, and ends this far ahead of where he comes out
    SUN_LINE_HIGH   = { 2.1, 1.3 },     -- how high it is (1 = as in your picture): in the air at first / when it lies on the ground
    SUN_LINE_LEAST  = 1.0,              -- (at first at least this many metres high, however short the charge was)
    SUN_LINE_UP     = 0.95,             -- at first its middle is this high above the ground: at the horse's body; then it
    SUN_LINE_FALL   = 0.5,              -- sinks into burning ground in this many seconds...
    SUN_LINE_LIFE   = 2.6,              -- ...and burns this long
    SUN_LINE_ALONE  = true,             -- the little streaks he left as he walked go out when he charges: only the one line is left
    SUN_DASH_COOLDOWN = 0.7,
    SUN_DASH_DROP   = 15,               -- if there is no ground where he comes out he is put back after this fall

    -- REAL BLADES: hidden real game blades driven through what the sword's cuts and the waves hit
    REAL_BLADES     = true,
    BLADE_STAB      = "energy_saber",   -- the game's own Energy Saber cuts what the sword cuts...
    BLADE_HIT       = "energy_saber",   -- ...and everything a flame slash or the crescent passes through
    BLADE_POOL      = 3,                -- sabers kept ready (hidden, far above) once he has drawn his sword
    BLADE_GAP       = 0.25,             -- a used one is replaced at most this often
    SABER_SWITCH    = true,             -- a waiting saber is switched off, and on as it strikes
    SABER_SPEED     = 22, SABER_BACK = 0.35,   -- a slash's saber crosses the body edge first, this fast
    BLADE_SPEED     = 32, BLADE_BACK = 0.45, BLADE_LIFE = 0.30, BLADE_VISIBLE = false, BLADE_TIP = 0,
    PARK_Y          = 90,

    -- AUTO: hunting on its own
    START_AUTO      = false,
    AUTO_SEEK       = 16,
    AUTO_KEEP       = { 4.5, 8 },       -- the distance it likes to keep from its prey

    -- HIS LIFE
    HEALTH          = 500,
    DAMAGE_TAKEN    = 1.0,              -- the damage of the game's weapons counts this many times (2 = he is hurt twice as much)
    REGEN           = 0,                -- health a second he gets back when he has not been hurt for 4 seconds (0 = none)
    HIT_LEAST       = 6,                -- a hit that the game gives no damage for counts as this much
    HIT_IGNORE      = 0.8,              -- less than this is no hit
    HIT_TOUCH       = 8,                -- damage the game gives while something slow is right next to him counts from this much
                                        -- (leaning on him, or being pushed along by the horse, is no hit)
    HIT_RUN         = 25,               -- ...and this hard while he rides fast into them
    HIT_MOST        = 260,              -- one hit never takes more than this
    -- BLUNT ATTACKS: fists, kicks, bats, hammers, thrown and falling things, a car. The game gives little or no damage for
    -- them, so he works it out himself: BLUNT_DAMAGE x how fast it came at him (metres a second) x its weight
    -- (a fist 1, a bat or a hammer 3, an anvil 7: see BLUNT_HEAVY). A quick punch takes about 16, a good swing of a bat 43
    HURT_BLUNT      = true,             -- (false: only what the game itself gives damage for hurts him, such as bullets)
    BLUNT_DAMAGE    = 2.0,
    BLUNT_SPEED     = 4,                -- slower than this is no blow: leaning on him, walking into him, being pushed along
    BLUNT_SLOW      = 2.5,              -- (heavy things hurt from a lower speed on: a bat or a crate from this one)
    BLUNT_FAST      = 25,               -- faster than this counts as this
    BLUNT_HEAVY     = { 0.7, 12 },      -- the weight counts to this power; more than 12 counts as 12
    BLUNT_GAP       = 0.3,              -- the same thing striking again so soon is still the same blow (its hardest moment counts)
    BLUNT_MINE      = 0.9,              -- what he himself hit, threw or hauled in the last 0.9 s does not hurt him by bumping into him
    BLUNT_LOOK      = { 3.2, 8 },       -- how near (metres) limbs / whole bodies and things are watched, to know how fast they come
    BLUNT_LOOKS     = 4,                -- (so many looks a tick)
    BLUNT_SUDDEN    = 10,               -- what came from outside faster than he could notice it counts as this fast
    BLUNT_NOT       = { "bullet", "pellet", "laserbeam" },      -- (for these the game gives the damage itself)
    BLUNT_TOOLS     = { "saw", "drill", "grind" },              -- pressed against him slowly these hurt all the same
    -- HE DOES NOT BURN: what he stands on, what can be hit, the chip and its devices are hidden things of the game, and its
    -- fire burns things away. They are felt in turns (his block every other tick): what is hot or burning is put out and
    -- cooled at once, and for a while after that all of them are, again and again
    FIRE_PROOF      = 14,               -- burns of up to this much (ten times a second) do not hurt him
    FIRE_HOT        = 25,               -- so many degrees above normal is hot
    FIRE_WATCH      = 2,                -- everything is cooled for this long after the last fire was found
    BODY_TEMP       = 22,               -- (normal, if the game does not say what is)
    -- HE DOES NOT FALL THROUGH THE GROUND: when he falls this far (metres) below the place where he last stood, and out of
    -- the picture, that ground did not hold him: he is put back there on a fresh block (and if it happens again at once, in
    -- the middle of the screen)
    SINK            = 22,
    SINK_BURNT      = 3,                -- ...if his block has just been burning
    SPARE_ALIAS     = "metal_plate",    -- what a new spare is made of (a name from the game's own list)...
    HIT_ALIAS       = "plastic_plate",  -- ...and a new block that can be hit, if there is none left to copy
    CHIP_LIES       = 0.13,             -- the chip lies on the floor (its middle this far above it), but nothing can touch it
    -- RED when he is hurt: he and the horse turn this red at once, for so long, then it fades for so long
    HURT_RED        = { 0.92, 0.05, 0.04 },           -- (his bright pieces are tinted this; the dark ones get red pictures over them)
    HURT_RED_FIRE   = { 1.0, 0.26, 0.10 },            -- the burning horse and its coat of fire (a lighter red: their flames stay visible)
    HURT_FLASH      = { 0.12, 0.40 },
    -- BLOOD when he is hurt: a cloud of blood (your pictures) and drops, from where he was hit
    HURT_BLOOD      = { 0.75, 1.5 },    -- the cloud's size in metres: a small hit / a big one
    HURT_DROPS      = { 2, 5 },
    HURT_DRIP       = 5,                -- near 0 health he bleeds this many times as fast
    -- THE FALL at 0 health
    FALL_TIME       = 1.25,             -- the horse breaks down under him in this many seconds
    REVIVE_AFTER    = 3,                -- pressing any button this long after the fall makes them rise again
    REVIVE_TIME     = 0,                -- (more than 0: they rise by themselves after so many seconds)
    RISE_TIME       = 1.6,
    -- the colliders: { name, piece, width (m) } (each is a hidden solid block placed on the drawing)
    HITBOX = {
        { k = "hbody",  w = 0.70 },
        { k = "hneck",  w = 0.36 },
        { k = "rider",  w = 0.42 },
    },
    HB_SEND_POS     = 0.01, HB_SEND_ANG = 1.0, HB_FLOOR_GAP = 0.08,

    -- PANEL: buttons (names as shown) in order; the joystick is called MOVE
    PAD_INPUT       = "pad",
    BUTTONS         = { "run", "jump", "scream", "chain", "sword", "army", "stab", "flames", "charge", "auto" },
    BUTTON_NAMES    = { run = "RUN", jump = "JUMP", scream = "SCREAM", chain = "CHAIN", sword = "SWORD", army = "ARMY",
                        stab = "STAB", flames = "FLAMES", charge = "CHARGE", auto = "AUTO" },

    -- living detection and safety limits
    TRIG_LIVING     = { 44, 18, 1 },    -- how wide and how high he senses livings (metres), and how high its middle is above his feet
    TRIG_ALL        = { 16, 11, 3 },    -- ...and things: high enough to see coming what falls on him from above
    SCAN_EVERY      = 0.25,
    TRIG_LIST_MAX   = 200,
    TRIG_WIGGLE     = 0.04,             -- the triggers are always moved this far back and forth (they notice who comes
                                        -- in as they move)
    KEEP_FAR        = 45,               -- a living once found is followed until it is this far away, or gone
    MAP_EVERY       = 3,                -- while he knows of no living, the whole map is looked through this often
    WHOLE_PARTS     = 4,                -- fewer parts than this = a loose piece of a body: he goes for whole ones first
    MAX_ROOTS       = 12,
    MAX_OBJS        = 12,
    MAX_PARTS       = 24,
    BODY_WORDS      = { "head", "body", "arm", "leg", "hand", "foot", "torso", "neck" },
    LIVING_MIN_PARTS = 3,
    CLASSIFY_PER_SCAN = 1,              -- a new body is looked at (its parts, their names) one at a time
    NOT_LIVING_KEYWORDS = { "chip", "trigger", "synth", "controller", "lamp", "sensor" },
    NEVER_TOUCH     = { "ground", "floor", "terrain", "map", "wall", "chip", "lua", "trigger", "synth", "controller" },
    -- THE LOAD: the save runs the chip this many times a second (the builder reads it from here), with at
    -- most this many game calls in one tick, of every kind (effects wait a tick when it is reached; the
    -- horse, its rider and your buttons never do)
    TICKS           = 30,
    CALL_BUDGET     = 118,
    -- if the game still cannot keep up (the ticks come late), smoke, fire and skeletons get this much less
    -- of the budget, step by step, until it can
    GOVERNOR        = true, GOVERNOR_STEP = 0.18, GOVERNOR_STEPS = 3,
    -- a hidden picture is lifted this far above the floor, out of the triggers' boxes
    PARK_HIDDEN     = true, PARK_UP = 45,
    -- a picture is only sent to the game when it moved (metres), turned (degrees), grew (part of its
    -- size) or faded more than this
    SEND_POS        = 0.005, SEND_ANG = 0.5, SEND_SCALE = 0.05, SEND_ALPHA = 0.07,
    COLOR_AGAIN     = 4,                -- a colour that does not change is sent again this often (seconds)
    -- how the drawing follows the hidden block: this much of the way to it, 60 times a second (sideways,
    -- up-down)
    FOLLOW          = { 0.5, 0.35 },
    -- how softly he goes back to his riding pose after a move (0..1, 60 times a second)
    POSE_BACK       = 0.13,
    SHAKE_ON        = true,

    -- sound: 6 hidden synthesizers
    SOUND_ON        = true,
    SOUND_VOLUME    = 1.0,
    NOTE_MIN        = 0.05,
    SYNTH_INPUTS    = { "synth", "synth2", "synth3", "synth4", "synth5", "synth6" },
    WAVE = { sine = 0, square = 1, triangle = 2, noise = 3 },
    -- { seconds, wave, start pitch, pitch change per second, lowest, highest, wobble, wobble speed,
    --   volume, fade-in, hold, fade-out }      (pitch: A4 = 1)
    CUE = {
        clop     = { 0.07, "noise",    0.45, -2.0,  0.25, 0.50, 0,    0,  55, 0.002, 0.02, 0.04 },
        clop2    = { 0.08, "noise",    0.35, -1.5,  0.20, 0.40, 0,    0,  60, 0.002, 0.02, 0.05 },
        neigh    = { 1.00, "triangle", 1.55, 0.5,   0.90, 2.30, 0.28, 24, 70, 0.04,  0.55, 0.40 },
        scream   = { 1.50, "square",   2.00, -0.55, 0.90, 2.60, 0.38, 29, 85, 0.02,  0.95, 0.50 },
        shriek   = { 1.30, "noise",    1.40, -0.45, 0.50, 1.60, 0.30, 17, 75, 0.03,  0.80, 0.45 },
        bellow   = { 1.30, "triangle", 0.42, -0.10, 0.25, 0.50, 0.06, 11, 80, 0.05,  0.80, 0.45 },
        snort    = { 0.30, "noise",    0.55, -0.8,  0.30, 0.60, 0.10, 30, 65, 0.01,  0.10, 0.18 },
        whoosh   = { 0.30, "noise",    0.55, 1.8,   0.45, 1.30, 0,    0,  60, 0.03,  0.08, 0.18 },
        flare    = { 0.55, "noise",    0.35, 1.2,   0.30, 1.00, 0.15, 13, 70, 0.05,  0.20, 0.30 },
        clink    = { 0.06, "square",   2.60, -4.0,  1.80, 2.80, 0,    0,  50, 0.002, 0.02, 0.04 },
        rattle   = { 0.45, "noise",    1.60, -0.6,  1.00, 1.80, 0.35, 38, 55, 0.01,  0.25, 0.18 },
        shing    = { 0.45, "triangle", 2.10, 1.6,   1.90, 3.00, 0.02, 40, 55, 0.005, 0.20, 0.24 },
        slash    = { 0.18, "noise",    1.20, -4.0,  0.40, 1.30, 0,    0,  75, 0.005, 0.05, 0.12 },
        stab     = { 0.14, "noise",    1.10, -3.5,  0.40, 1.20, 0,    0,  85, 0.002, 0.04, 0.09 },
        sizzle   = { 0.60, "noise",    1.70, -0.4,  1.20, 1.80, 0.25, 31, 55, 0.02,  0.35, 0.22 },
        smash    = { 0.30, "noise",    0.55, -1.2,  0.20, 0.60, 0,    0,  95, 0.003, 0.08, 0.20 },
        thud     = { 0.35, "sine",     0.30, -0.45, 0.08, 0.34, 0,    0,  95, 0.005, 0.08, 0.25 },
        crack    = { 0.12, "square",   1.80, -6.0,  0.50, 1.90, 0,    0,  80, 0.002, 0.02, 0.09 },
        crunch   = { 0.16, "noise",    1.30, -3.0,  0.40, 1.40, 0,    0,  80, 0.002, 0.04, 0.11 },
        squelch  = { 0.32, "noise",    0.40, -0.5,  0.20, 0.50, 0.15, 21, 75, 0.01,  0.12, 0.18 },
        groan    = { 1.10, "triangle", 0.30, -0.06, 0.18, 0.34, 0.05, 7,  60, 0.10,  0.55, 0.40 },
        growl    = { 0.80, "square",   0.22, -0.05, 0.15, 0.26, 0.04, 23, 45, 0.06,  0.40, 0.30 },
        rumble   = { 1.20, "noise",    0.22, 0.10,  0.15, 0.40, 0.05, 9,  80, 0.10,  0.70, 0.35 },
        chitter  = { 0.18, "square",   2.30, 1.0,   2.00, 2.80, 0.20, 60, 35, 0.005, 0.08, 0.08 },
        hurt     = { 0.35, "triangle", 0.40, -0.6,  0.16, 0.45, 0.04, 30, 70, 0.01,  0.10, 0.22 },
        sunrise  = { 0.70, "noise",    0.40, 1.9,   0.35, 1.80, 0.12, 19, 80, 0.06,  0.42, 0.22 },
        suntone  = { 0.75, "triangle", 0.60, 1.7,   0.50, 1.90, 0.05, 27, 60, 0.08,  0.45, 0.22 },
        sunburst = { 0.60, "noise",    1.30, -1.9,  0.25, 1.40, 0.10, 23, 95, 0.004, 0.18, 0.40 },
        dash     = { 0.34, "noise",    1.90, -4.6,  0.35, 2.00, 0,    0,  95, 0.002, 0.10, 0.23 },
        dashtone = { 0.26, "square",   1.50, -4.2,  0.35, 1.60, 0,    0,  55, 0.002, 0.06, 0.18 },
        crackle  = { 0.16, "noise",    1.50, -1.0,  1.10, 1.80, 0.35, 47, 40, 0.004, 0.07, 0.08 },
        sundown  = { 0.65, "noise",    1.10, -1.2,  0.30, 1.20, 0.15, 17, 60, 0.03,  0.25, 0.36 },
        -- FIRE. Low noise is its roar, high noise that jumps about is its crackle
        roar     = { 0.95, "noise",    0.24, 0.30,  0.19, 0.56, 0.10, 9,  88, 0.06,  0.44, 0.45 },
        whoomp   = { 0.50, "noise",    0.15, 1.9,   0.14, 0.82, 0.05, 15, 100, 0.006, 0.14, 0.35 },
        rush     = { 0.32, "noise",    0.28, 3.6,   0.26, 1.40, 0.13, 24, 98, 0.015, 0.12, 0.18 },
        pops     = { 0.44, "noise",    1.35, 0.2,   0.55, 2.50, 0.80, 71, 48, 0.004, 0.27, 0.16 },
        crackle2 = { 0.12, "noise",    2.20, -6.0,  0.90, 2.45, 0.50, 90, 46, 0.002, 0.04, 0.07 },
        hiss     = { 0.95, "noise",    2.30, -1.3,  0.90, 2.50, 0.16, 33, 42, 0.02,  0.30, 0.60 },
        boom     = { 0.60, "sine",     0.24, -0.33, 0.06, 0.26, 0,    0,  100, 0.003, 0.15, 0.44 },
        burning  = { 14.0, "noise",    0.31, 0.0,   0.16, 0.52, 0.13, 13, 46, 0.35,  12.9, 0.60 },      -- (the steady fire of the sun form)
        moan     = { 1.30, "triangle", 0.95, -0.62, 0.22, 1.05, 0.10, 19, 80, 0.03,  0.60, 0.65 },
        boing    = { 0.25, "sine",     0.40, 2.5,   0.30, 1.20, 0,    0,  55, 0.01,  0.05, 0.15 },
    },
    CUE_JITTER   = 0.08,
    CUE_HOOF     = { "clop" },
    CUE_HOOF2    = { "clop2" },
    CUE_HOOF_SUN = { "clop2", "crackle2" },              -- (hooves of fire)
    CUE_NEIGH    = { "neigh", "snort" },
    CUE_SCREAM   = { "scream", "shriek", "bellow", "roar" },
    CUE_SNORT    = { "snort", "crackle" },
    CUE_FLARE    = { "whoomp", "pops" },
    CUE_THROW    = { "rush", "rattle" },
    CUE_CATCH    = { "clink", "rattle", "thud", "whoomp" },
    CUE_SWING    = { "rush", "slash" },                  -- every stroke of the sword: the rush of its flames
    CUE_CUT      = { "boom", "squelch", "pops" },        -- ...and where it bites
    CUE_FLING    = { "smash", "boom", "whoomp" },
    CUE_DRAW     = { "shing", "whoomp", "pops" },
    CUE_SHEATHE  = { "shing", "hiss" },
    CUE_RAISE    = { "roar", "pops" },
    CUE_GREAT    = { "rush", "slash", "whoomp", "roar" },
    CUE_SLAM     = { "boom", "smash", "pops" },          -- the great slash hits the ground
    CUE_SLASH    = { "rush", "whoomp" },
    CUE_BURN     = { "whoomp", "sizzle" },
    CUE_ARMY     = { "rumble", "growl", "roar" },
    CUE_RISE     = { "rattle", "crack", "whoomp" },
    CUE_SKEL_CUT = { "slash", "crunch" },
    CUE_SKEL_RUN = { "rattle" },
    CUE_CRUMBLE  = { "crunch", "rattle", "hiss" },
    CUE_CHARGE   = { "neigh", "rumble", "roar" },
    CUE_RAM      = { "smash", "thud", "whoomp" },
    CUE_OVERCHARGE = { "sunrise", "suntone", "neigh", "roar" },
    CUE_SUNBURST = { "sunburst", "boom", "whoomp", "roar" },
    CUE_DASH     = { "dash", "dashtone", "whoomp", "roar" },
    CUE_CRACKLE  = { "crackle", "crackle2" },
    CUE_SUNDOWN  = { "sundown", "hiss" },
    CUE_HURT     = { "hurt", "squelch" },
    CUE_DIE      = { "moan", "bellow", "squelch" },
    CUE_CRASH    = { "boom", "smash", "hiss" },
    CUE_STICK    = { "shing", "thud" },                  -- the sword sticks in the ground
    CUE_REVIVE   = { "whoomp", "roar", "neigh" },
    CUE_JUMP     = { "whoosh", "snort" },
    CUE_LAND     = { "thud", "clop2", "crackle2" },
    -- the fire that always burns on him: a crackle now and then (seconds between two, and how loud), quietest when he
    -- just stands there, louder with the sword in his hand, and quick and loud when the horse burns
    CRACKLES     = { idle = { 1.1, 2.6, 0.45 }, sword = { 0.7, 1.7, 0.6 }, sun = { 0.22, 0.55, 0.85 }, down = { 1.6, 3.4, 0.35 } },
    CRACKLE_CUES = { "crackle", "crackle2", "pops" },

    -- SPRITES: each drawn piece is one hidden object in the save, found by its sorting order. Listed
    -- back to front (a higher order is drawn on top).
    PIECES = {
        { kind = "hlowB",  tex = "h_hlowB",  o = 30000 }, { kind = "hupB",   tex = "h_hupB",   o = 30010 },
        { kind = "flowB",  tex = "h_flowB",  o = 30020 }, { kind = "fupB",   tex = "h_fupB",   o = 30030 },
        { kind = "legB",   tex = "r_farleg", o = 30050 }, { kind = "tail",   tex = "h_tail",   o = 30070 },
        { kind = "hbody",  tex = "h_body",   o = 30080 },
        { kind = "hupF",   tex = "h_hup",    o = 30090 }, { kind = "hlowF",  tex = "h_hlow",   o = 30100 },
        { kind = "fupF",   tex = "h_fup",    o = 30110 }, { kind = "flowF",  tex = "h_flow",   o = 30120 },
        { kind = "uarmB",  tex = "r_uarm",   o = 30130 }, { kind = "foreB",  tex = "r_fararm", o = 30140 },
        { kind = "hneck",  tex = "h_neck",   o = 30160 },
        { kind = "cape3",  tex = "r_cape3",  o = 30170 }, { kind = "cape2",  tex = "r_cape2",  o = 30180 },
        { kind = "cape1",  tex = "r_cape1",  o = 30190 }, { kind = "trunk",  tex = "r_trunk",  o = 30200 },
        { kind = "thighF", tex = "r_thigh",  o = 30230 }, { kind = "shinF",  tex = "r_shin",   o = 30240 },
        { kind = "footF",  tex = "r_foot",   o = 30250 },
        { kind = "scabbard", tex = "scabbard", o = 30270 }, { kind = "sword", tex = "sword_full", o = 30272 },
        { kind = "hilt",   tex = "hilt",     o = 30275 },
        { kind = "uarmF",  tex = "r_uarm",   o = 30280 }, { kind = "foreF",  tex = "r_fore",   o = 30290 },
        { kind = "handF",  tex = "r_hand",   o = 30300 }, { kind = "head",   tex = "r_head",   o = 30310 },
        -- the burning horse (your picture, cut at the same joints): each piece lies just over the dark one
        { kind = "stail",  tex = "s_tail",   o = 30072 }, { kind = "sbody",  tex = "s_body",   o = 30082 },
        { kind = "shupF",  tex = "s_hup",    o = 30092 }, { kind = "shlowF", tex = "s_hlow",   o = 30102 },
        { kind = "sfupF",  tex = "s_fup",    o = 30112 }, { kind = "sflowF", tex = "s_flow",   o = 30122 },
        { kind = "sneck",  tex = "s_neck",   o = 30162 },
    },
    -- ...and the pixel in each of its pictures that sits on the joint
    SUN_AT = {
        sbody = { 54.5, 28.5 }, sneck = { 36, 50 }, stail = { 15.5, 8 },
        sfupF = { 11.5, 3 }, sflowF = { 8.5, 3 }, shupF = { 11, 3 }, shlowF = { 4.5, 3 },
    },
    -- effects: { kind, picture, first sorting order, how many } (orders step by 10)
    FX = {
        { k = "pool",   tex = "pool",   o = 28000, n = 2 },
        { k = "smoke",  tex = "smoke",  o = 28400, n = 3 },
        { k = "smoke2", tex = "smoke2", o = 28550, n = 3 },
        { k = "dust",   tex = "dust",   o = 28700, n = 2 },
        { k = "streak1", tex = "streak1", o = 28800, n = 2 },     -- the fire trail: your three streaks of fire
        { k = "streak2", tex = "streak2", o = 28820, n = 2 },
        { k = "streak3", tex = "streak3", o = 28840, n = 2 },
        { k = "line", tex = "fire_line", o = 28860, n = 2 },      -- the great line of fire of an instant charge (your picture, in one piece)
        { k = "sklegB", tex = "sk_leg",  o = 29000, n = 3 },
        { k = "skarmB", tex = "sk_arm",  o = 29100, n = 3 },
        { k = "skbody", tex = "sk_body", o = 29200, n = 3 },
        { k = "sklegF", tex = "sk_leg",  o = 29300, n = 3 },
        { k = "skarmF", tex = "sk_armF", o = 29400, n = 3 },
        { k = "bone",   tex = "bone",    o = 29500, n = 1 },
        { k = "wharm", tex = "w_arm", o = 29610, n = 1 },     -- the white-haired skeleton that climbs out (one set)
        { k = "whleg", tex = "w_leg", o = 29620, n = 1 },
        { k = "whtrunk", tex = "w_trunk", o = 29630, n = 1 },
        { k = "whhead", tex = "w_head", o = 29640, n = 1 },
        { k = "whshin", tex = "w_shin", o = 29650, n = 1 },
        { k = "whthigh", tex = "w_thigh", o = 29660, n = 1 },
        { k = "whuarm", tex = "w_uarm", o = 29670, n = 1 },
        { k = "whfore", tex = "w_fore", o = 29680, n = 1 },
        { k = "mound",  tex = "mound",   o = 29700, n = 1 },     -- the broken earth a skeleton climbs out of (in front of it)
        -- the coat of fire of the burning horse: just over its tail, its body, its neck, and its legs
        { k = "coatT", tex = "f_tail", o = 30074, n = 1 },
        { k = "coatB1", tex = "f_body1", o = 30084, n = 1 },
        { k = "coatB2", tex = "f_body2", o = 30086, n = 1 },
        { k = "coatN1", tex = "f_neck1", o = 30164, n = 1 },
        { k = "coatN2", tex = "f_neck2", o = 30166, n = 1 },
        { k = "coatL", tex = "f_leg", o = 30124, n = 2 },
        { k = "coatF", tex = "f_leg", o = 30034, n = 2 },
        -- the red pictures for the moment he is hurt: each just over the piece it covers
        { k = "redtail", tex = "red_tail", o = 30071, n = 1 }, { k = "redbody", tex = "red_body", o = 30081, n = 1 },
        { k = "redhup", tex = "red_hup", o = 30091, n = 1 }, { k = "redhlow", tex = "red_hlow", o = 30101, n = 1 },
        { k = "redfup", tex = "red_fup", o = 30111, n = 1 }, { k = "redflow", tex = "red_flow", o = 30121, n = 1 },
        { k = "redneck", tex = "red_neck", o = 30161, n = 1 }, { k = "redtrunk", tex = "red_trunk", o = 30201, n = 1 },
        { k = "redthigh", tex = "red_thigh", o = 30231, n = 1 }, { k = "redshin", tex = "red_shin", o = 30241, n = 1 },
        { k = "redfoot", tex = "red_foot", o = 30251, n = 1 }, { k = "reduarm", tex = "red_uarm", o = 30281, n = 1 },
        { k = "redfore", tex = "red_fore", o = 30291, n = 1 }, { k = "reduarmB", tex = "red_uarm", o = 30131, n = 1 },
        { k = "redforeB", tex = "red_farm", o = 30141, n = 1 },
        { k = "eyefire", tex = "fire_eye", o = 30163, n = 1 },     -- fire from the horse's eye (just over its head)
        { k = "halo",   tex = "halo",   o = 30305, n = 1 },       -- the soft glow round his flame head (just behind it)
        { k = "swfire1", tex = "fire_sw1", o = 30264, n = 1 },     -- fire behind the sword's blade (just under the sword)
        { k = "swfire2", tex = "fire_sw2", o = 30266, n = 1 },
        { k = "fire",   tex = "flame",  o = 31000, n = 3 },
        { k = "fire2",  tex = "flame2", o = 31200, n = 3 },
        { k = "blood",  tex = "blood",  o = 31400, n = 5 },
        { k = "gore1",  tex = "gore1",  o = 31450, n = 1 },      -- your clouds of blood, when he is hit
        { k = "gore2",  tex = "gore2",  o = 31460, n = 1 },
        { k = "chain",  tex = "chain_long", o = 31600, n = 3 },
        { k = "gash",   tex = "gash",   o = 31900, n = 1 },
        { k = "wave",   tex = "wave",   o = 32000, n = 3 },
        { k = "swirl",  tex = "swirl",  o = 32200, n = 2 },
        { k = "ring",   tex = "ring",   o = 32600, n = 1 },
        { k = "spark",  tex = "spark",  o = 32700, n = 1 },     -- (the game keeps orders at most 32767)
    },
    -- which piece each red picture lies over
    RED_OVER = { { "tail", "redtail" }, { "hbody", "redbody" }, { "hupF", "redhup" }, { "hlowF", "redhlow" }, { "fupF", "redfup" },
                 { "flowF", "redflow" }, { "hneck", "redneck" }, { "trunk", "redtrunk" }, { "thighF", "redthigh" },
                 { "shinF", "redshin" }, { "footF", "redfoot" }, { "uarmF", "reduarm" }, { "foreF", "redfore" },
                 { "uarmB", "reduarmB" }, { "foreB", "redforeB" } },
    -- the coat of fire: the pixel in each picture that sits on the joint of its piece
    COAT_AT = { coatB1 = { 79.5, 45.5 }, coatB2 = { 76.5, 36.5 }, coatN1 = { 51, 59 }, coatN2 = { 52, 58 },
                coatL = { 19, 20 }, coatF = { 19, 20 }, coatT = { 31, 26 } },
    -- the streaks lie on the ground: from the middle of the picture down to the edge of the fire (part of its height)
    STREAK_LOW = { streak1 = 0.42, streak2 = 0.44, streak3 = 0.33 },
    LINE_SHAPE = 70 / 956,              -- (how high your picture of the line is for its length)
    LINE_LOW = 0.46,
    -- the white-haired skeleton: the joint each part turns about (pixels from the left and top of its picture)
    WHITE = {
        { k = "wharm", tex = "w_arm", at = { 5.5, 4.5 } },
        { k = "whleg", tex = "w_leg", at = { 8.5, 1.5 } },
        { k = "whtrunk", tex = "w_trunk", at = { 59.5, 53.5 }, own = { 46, 27 } },     -- (own: where the trunk is in it, without the tail)
        { k = "whhead", tex = "w_head", at = { 36.5, 35 } },
        { k = "whshin", tex = "w_shin", at = { 6.5, -2 } },
        { k = "whthigh", tex = "w_thigh", at = { 6.5, 1.5 } },
        { k = "whuarm", tex = "w_uarm", at = { 5.5, 4.5 } },
        { k = "whfore", tex = "w_fore", at = { 5.5, 0 } },
    },
    -- pixel size of each picture
    TEX = { h_body = { 85, 37 }, h_neck = { 50, 49 }, h_tail = { 7, 40 }, h_fup = { 16, 25 }, h_flow = { 16, 26 },
            h_hup = { 26, 27 }, h_hlow = { 26, 29 },
            h_fupB = { 16, 25 }, h_flowB = { 16, 26 }, h_hupB = { 26, 27 }, h_hlowB = { 26, 29 },
            s_body = { 104, 58 }, s_neck = { 88, 68 }, s_tail = { 24, 54 }, s_fup = { 26, 28 }, s_flow = { 18, 34 },
            s_hup = { 32, 30 }, s_hlow = { 20, 34 }, streak1 = { 247, 49 }, streak2 = { 233, 57 }, streak3 = { 229, 36 },
            fire_line = { 512, 70 },
            r_head = { 179, 118 }, halo = { 128, 128 }, r_torso = { 31, 28 }, r_cape1 = { 23, 29 }, r_cape2 = { 32, 29 }, r_cape3 = { 32, 28 },
            r_middle = { 14, 14 }, r_waist = { 18, 13 }, r_thigh = { 23, 20 }, r_shin = { 27, 39 }, r_foot = { 21, 20 },
            r_uarm = { 21, 23 }, r_fore = { 22, 19 }, r_hand = { 12, 16 },
            r_trunk = { 31, 47 }, r_farleg = { 28, 55 }, r_fararm = { 31, 28 }, sword_full = { 82, 198 },
            sword = { 82, 198 }, hilt = { 82, 198 }, scabbard = { 9, 48 }, flame = { 55, 25 }, flame2 = { 55, 36 },
            gash = { 74, 256 }, wave = { 144, 256 },
            fire_sw1 = { 64, 112 }, fire_sw2 = { 64, 112 }, fire_eye = { 46, 22 },
            f_body1 = { 128, 74 }, f_body2 = { 126, 64 }, f_neck1 = { 98, 70 }, f_neck2 = { 100, 72 },
            red_tail = { 7, 40 }, red_body = { 85, 37 }, red_hup = { 26, 27 }, red_hlow = { 26, 29 }, red_fup = { 16, 25 }, red_flow = { 16, 26 }, red_neck = { 50, 49 },
            red_trunk = { 31, 47 }, red_thigh = { 23, 20 }, red_shin = { 27, 39 }, red_foot = { 21, 20 }, red_uarm = { 21, 23 }, red_farm = { 31, 28 }, red_fore = { 22, 19 },
            f_leg = { 28, 48 }, f_tail = { 34, 68 }, gore1 = { 77, 79 }, gore2 = { 77, 89 },
            w_arm = { 17, 84 }, w_leg = { 22, 110 }, w_trunk = { 73, 56 }, w_head = { 56, 39 },
            w_shin = { 22, 63 }, w_thigh = { 12, 47 }, w_uarm = { 11, 38 }, w_fore = { 17, 47 },
            chain_long = { 8, 122 }, swirl = { 36, 36 }, pool = { 113, 18 }, mound = { 112, 42 }, smoke = { 142, 117 },
            smoke2 = { 98, 99 },
            blood = { 6, 6 }, dust = { 48, 40 }, ring = { 128, 128 }, spark = { 48, 48 },
            sk_body = { 30, 46 }, sk_leg = { 12, 34 }, sk_arm = { 10, 30 }, sk_armF = { 14, 52 }, bone = { 9, 6 } },
    CARRIER_SCAN_PER_TICK = 12,

    EXPOSE_STATE = false,
}
