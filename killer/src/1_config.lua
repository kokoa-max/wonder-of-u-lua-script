--[[
    OUTIS, a killer for Melon Sandbox (Lua chip)

    Nobody (that is what his name means) wears a black suit so that he leaves no traces, and white gloves so that he leaves no scent. The wound on his face still bleeds a little: a thin run down to
    his chin, now and then a drop falls (more in his golden form, never while he fights). His only weapon is a golden handle with a chain. For every
    attack a black liquid pours out of it and takes the shape of one of nine weapons, drawn by chance. He knows at least two moves with each of them, and they take turns:

        1  lance             drawn back until his elbow stands out behind him, then one straight thrust in a deep step; or he leaps high and comes down on you with it
        2  hatchet           up from below while he already turns his back to you; or he is gone, stands behind you, and the axe comes over his head and down
        3  stiletto          low before him, then one very quick stab, his other fist on his belt; or a barrage: eleven stabs, faster than you can look, and a big last one
        4  bastard sword     in both hands from behind his head down to the ground; or low through you with violet lightning round his legs
        5  rapier            drawn back like a bow, straight through you; or through you, round, and through you once more, then a salute
        6  hammer            he leaps and comes down with it: the ground jumps, everybody near is thrown up; or from far behind him along the ground and up
        7  greatsword        longer than he is tall; one huge blow down from his shoulder, his other hand in his pocket; or a somersault, and both hands smash it down
        8  whip              it catches you from far away and pulls you to him; or it lashes you three times, from above, from below and across
        9  scythe            he is behind you, the scythe over his head, and once all the way round him; or its hook catches you low and pulls you in; or he dashes through you and it ends high behind him

    HE COUNTS THEM IN FRENCH, white letters on a black strip above his head: Un, Deux, Trois, Quatre, Cinq, Six, Sept, Huit, Neuf. The word tells you how many of his nine weapons he has used now;
    at Neuf he has used all of them. In the red skill he counts from Un to Neuf once more.

    HOW HE FIGHTS: he pulls the golden handle out of his breast pocket and tosses it from one hand into the other. He says the number and hops back, the ink shoots out and takes its shape; for a
    moment he stands completely still; then he snaps through you, and the whole cut is there at once: white light, a needle through the one he hit, a flash of fire; it falls apart into black ink. The
    last blow of a row is the hardest. When he is done the handle goes back into the pocket.

    WHO HE GOES FOR: any living, for every weapon the one that is nearest to him then. One of them carries his mark: at about the same distance that one comes first. Every ten seconds the mark goes on to
    another one by itself.
    HIS GOLDEN FORM: the first time his health is at 0 he does not fall. He turns the burnt side of his face to you, takes the golden handle out and looks at it like at a pocket watch; it ticks. Then
    a curtain of smoke closes over his face, and when it lifts the burn is worse and his hair has got grey. Golden fire bursts out of him and from now on burns behind him: 5000 new health, blue
    cuts, everything he does is quicker and harder, and your skill buttons get new pictures. The red skill is bigger in it: the world gets dark, three golden rings of light turn round every weapon,
    eight quick attacks into the whole group (the one with the mark is kept for the end), then the scythe, a moment of silence, and one last cut across the whole screen, after which he stands there with
    his back to you, one hand in his pocket. When that health is gone too, he falls for good; any button brings him back as he was in the beginning.

    HIS FIVE SKILLS: one press, and he uses several weapons one after the other, each of them drawn by chance:
        S1 green 2 weapons  -  S2 dark blue 3 weapons  -  S3 light blue 4 weapons  -  red all nine weapons, each one once
        yellow: one weapon only, three times. SWITCH chooses which one
    Press the next skill while he is still at it: he goes straight on with it as soon as he is through.
    THE RED ONE HAS TO BE EARNED: its button is gray until he has used every one of his weapons and has done his prescript. Then a black aura bursts out of his back and stays until you use it.

    HIS PRESCRIPTS: the golden handle gives them to him, he takes it out and looks at it. Three different things that he can do stand on the card on your screen, drawn by chance every time:
        moving:              run, walk (metres), jump, press SWITCH, stand still
        skills and weapons:  use S1, S2, S3 or the yellow skill, land hits with one certain weapon, strike with so many different weapons
        fighting:            kill, land hits, hits in a row without being hit (COMBO), a kill with one certain weapon (yellow skill and SWITCH), kill the one with his mark, hit two at once,
                             kill without being hit
    When all three are done the handle beeps and says CLEAR_, and until he has used the red skill his attacks are wilder: quicker, harder, and behind every blow further cuts. After that the next one comes.
    The button PRESCRIPT: he looks at the handle and gets another one.
    THE TWO SECRET ONES have a red card. After two that he has done, the next one is a secret one, as long as he does not have its weapon yet. SWITCH reaches it after his nine weapons:
        SAIKAI               hit two at once three times, use the same skill again right away (twice), kill two. He gets HIS CLONE, made of the black liquid: it does everything he does, at the same moment,
                             but flipped. They stand back to back; in a fight it strikes from the other side of the one he goes for. The yellow skill draws a weapon by chance as long as it is there
        NURTURING WAY        never stop for 200 metres, run three of them over, kill one with the whip. He gets HIS MOTORCYCLE: the black liquid pours it out under him, the handle is plugged into its
                             flank and feeds it. The joystick drives it; he whips by himself whoever he passes, with six moves that take turns. All five skills are gray until he gets off (SWITCH)

    YOUR BUTTONS: joystick (he walks calmly) - the five skills - RUN - SWITCH (the weapon of the yellow skill, then his secret weapons) - PRESCRIPT - JUMP - AUTO (he fights on his own; touch the joystick
    and you have control again) - DEBUG (opens a window: which of his weapons can come, the prescript is done or not, his first or his golden form, his two secret weapons).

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
    WALK_SPEED      = 3.9,              -- his walk: it looks like his run, only slower
    WALK_LEAST      = 1.7,              -- ...when the joystick is only just pushed
    RUN_SPEED       = 10.5,             -- with RUN on
    RUN_LEAST       = 0.6,
    START_RUN       = false,            -- RUN is on from the start
    ACCEL           = 0.19,             -- how quickly he reaches his speed (0..1 in 1/60 s)
    JUMP_SPEED      = 7.5, JUMP_COOLDOWN = 0.5,
    TURN_TIME       = 0.12,
    JOY_NAME        = "MOVE", JOY_DEAD = 0.18, JOY_FULL = 0.92, JOY_FLAT = 0.5, JOY_UP = 0.72,
    JOY_JUMP        = false,            -- true: he also jumps when the joystick is pushed up
    JOY_STALE       = 0.6,              -- (only if the game does not tell whether your thumb is on the joystick: the very same value for so long means it is not)

    -- HOW HE STANDS, RUNS AND IS HURT (the poses of your three pictures)
    IDLE_POSE       = true,             -- standing he puts one hand in his trouser pocket and the other one on his chest (false: both arms hang down as in the drawing of him)
    IDLE_TIME       = 0.35,             -- ...so long it takes him to get into it once the golden handle is back in its pocket. His walk and his run go straight into it
    OPEN_HAND       = true,             -- his free hand is open (false: always his closed hand)
    -- walking and running he is always the pose of your picture; with every push he stretches out to the front and gathers again (left and right, never up and down)
    RUN_TWEEN       = { 0.75, 1.0 },    -- how far he stretches: walking, running (0 = not at all)
    RUN_BEAT        = { 1.9, 3.0 },     -- how many pushes a second: walking, running
    RUN_SWAY        = 9,                -- ...so far (pixels of his drawing) all of him goes to the front and back again with it
    RUN_LATE        = 0.9,              -- how much later his rear comes after his front (1.57 = a quarter of the way from one push to the next)
    RUN_WEIGHT      = 20,               -- how much his body stays behind when he shoots off, and swings on when he stops (0 = not at all)
    RUN_HARD        = { 0.65, 1.0 },    -- how much dust flies up: walking, running
    RUN_FROM        = 0.6,              -- from this speed on he is in the pose (m/s)
    RUN_DOWN        = 6.0,              -- when you let go of the joystick: from this speed on he straightens up, straight into the pose he stands in (m/s)
    RUN_WIND        = { 0.22, 0.62 },   -- the pale streaks behind him: walking, running (0 = none)
    RUN_GHOST       = { 0.16, 0.34 },   -- the pale ghosts that stay behind him: walking, running (0 = none)
    RUN_GHOST_EVERY = { 0.20, 0.095 },  -- ...one every so many seconds
    -- THE GOLDEN HANDLE sits in his breast pocket. He takes it out for an attack and puts it back when he is done
    TAKE_TIME       = { 0.08, 0.05 },   -- so long his hand goes to the pocket, so long it pulls the handle out
    TAKE_CALM = { 0.16, 0.16 },     -- the same when he only wants to look at it (his other hand does that)
    WATCH_UP = 5,                   -- so far he pushes it up out of that hand while he looks at it (in his pixels)
    TOSS_TIME       = 0.19,             -- then he tosses it from one hand to the other: so long it flies...
    TOSS_HIGH       = 30,               -- ...so high (in his pixels)...
    TOSS_TURNS      = 1,                -- ...and so many times it turns over
    PUT_AFTER       = 0.10,             -- ...so long after his last attack he puts it back,
    PUT_TIME        = { 0.16, 0.18 },   -- ...so long it goes to the pocket, and so long his empty hand sinks again

    -- HIS WEAPONS --------------------------------------------------
    WEAPONS         = { 1, 2, 3, 4, 5, 6, 7, 8, 9 },        -- which of his weapons can come (never the same one twice in a row). While you play the debug window switches each of them off and on
    WEAPON_NAMES    = { "LANCE", "HATCHET", "STILETTO", "SWORD", "RAPIER", "HAMMER", "GREATSWORD", "WHIP", "SCYTHE" },        -- (on your screen)
    -- EVERY WEAPON HAS TWO MOVES, the scythe has three. They take turns, so none of them looks the same twice in a row. (Take a number out, and that move never comes)
    MOVES           = { { 1, 12 }, { 2, 10 }, { 3, 13 }, { 4, 11 }, { 5, 14 }, { 6, 15 }, { 7, 16 }, { 8, 17 }, { 9, 18, 19 } },
    --                  lance hatch. stil. bast. rapier hammer great. whip  scythe  | the other move of: hatchet, bastard sword, lance, stiletto, rapier, hammer, greatsword, whip, scythe, and the scythe's third
    DAMAGE          = { 110,  90,   80,   140,  105,  165,  190,  85,   115,  95,   110,  115,  100,  115,  160,  195,  110,  120,  115,  110,  110,  115,  130,  140,  105 },      -- (the last six: the whip from his motorcycle)
    REACH           = { 2.85, 1.40, 1.95, 2.00, 2.10, 1.55, 2.55, 3.85, 2.30, 1.50, 1.95, 2.50, 2.05, 2.10, 1.90, 2.50, 3.85, 2.30, 2.00, 3.85, 3.85, 3.85, 3.85, 3.85, 3.85 },     -- how far it hits, from his middle
    STAND           = { 1.90, 0.90, 1.40, 1.30, 1.30, 1.15, 1.65, 2.65, 0.95, 1.00, 1.20, 1.45, 1.40, 1.30, 1.25, 1.55, 2.65, 1.40, 1.20, 2.65, 2.65, 2.65, 2.65, 2.65, 2.65 },     -- how far from his target he stands when he strikes
    THROW           = { { 15.0, 3.4 }, { 2.6, 7.6 }, { 4.2, 1.0 }, { 7.0, 4.4 }, { 4.6, 2.8 }, { 3.0, 9.0 }, { 4.4, -6.0 }, { -7.0, 1.8 }, { 6.4, 4.0 }, { 5.6, 2.8 }, { 4.8, 3.0 },
                        { 3.0, -9.0 }, { 6.0, 1.6 }, { 5.2, 3.0 }, { 2.4, 9.5 }, { 4.2, 5.0 }, { -1.5, -9.0 }, { -3.6, 1.6 }, { 3.4, 4.6 },
                        { 6.0, 3.4 }, { 5.0, 4.0 }, { 2.5, 9.0 }, { 5.0, 6.0 }, { 9.0, 6.0 }, { 5.0, 6.0 } },     -- how fast who he hits flies off (along his way, up)
    HEAVY           = { true, false, false, true, false, true, true, false, true, false, false, true, false, false, true, true, false, true, false, false, false, true, false, true, false },    -- a hard hit: more blood, a big burst of fire, everything stands still for longer
    HAMMER_WIDE     = 1.9,              -- the hammer: so far to both sides of where it lands everybody is hit
    LEAP            = 1.15,             -- ...and so high he leaps with it
    WHIP_HOLDS      = 0.45,             -- the whip keeps who it caught for so long, while it pulls
    THROW_LOW       = 3.4,              -- while another weapon follows he throws nobody up faster than this,
    THROW_FAR       = 10,               -- ...and nobody away faster than this
    FINISH          = { 1.45, 1.70 },   -- THE LAST BLOW OF A ROW is the hardest: so many times as far they fly, so many times as long everything stands still
    WAIT_FALL       = 0.45,             -- if his target is still high up in the air he waits for it, so long at most
    COUNT_NEXT      = 0.07,             -- he says the number, and so long later the ink pours out (for the first weapon: as soon as he has caught the handle, see TOSS_TIME)
    WORD_STAYS      = 0.95,             -- the word (Un, Deux ... Neuf) stays above his head for so long, or until the next one comes
    WORD_SIZE       = 1.0,              -- how big it is on your screen (1.5 = half as big again; 0 = he doesn't count)
    SCREEN_SIZE     = 1.0, SCREEN_STAYS = 2.0,      -- the little screen before his eyes, over his golden handle, that says PRESCRIPT_ and CLEAR_: how big, how long (0 = there is none)
    SCREEN_AWAY     = 0.20,     -- it begins so many metres in front of him, so that it never covers his face
    FORM_TIME       = 0.13,             -- the liquid needs so long to take the shape of the weapon
    WIND            = { 0.80, 0.55 },   -- how long he stands quite still before he strikes: the first blow of a row, all further ones (1 = as long as in the beginning)
    NEXT_AFTER      = 0.20,             -- so long he holds the pose of a blow before the next weapon comes
    MELT_TIME       = 0.18,             -- ...and to flow back into the handle
    STRETCH         = 1.0,              -- how much his weapons are drawn out while they move (0 = never, 1 = as I made it, 1.5 = more). Standing still they always look exactly as they are drawn
    SKILLS          = { green = 2, darkblue = 3, lightblue = 4, red = 9, yellow = 3 },      -- HIS SKILLS: so many attacks in a row, each weapon drawn by chance (9 = every one of WEAPONS once). Yellow: always the same weapon
    YELLOW_FIRST    = 0,                -- the weapon of the yellow skill at the start: its number, 0 = one by chance. The button SWITCH takes the next one
    RED_LOCKED      = true,             -- THE RED SKILL HAS TO BE EARNED: its button is gray until he has used every one of WEAPONS and has done his prescript (true), or it can always be used (false)
    START_READY     = false,            -- true: the red skill is ready from the start
    -- HIS PRESCRIPTS: the golden handle gives it to him, three different things to do. Every one is drawn by chance, the first one too: one thing out of each of the three lists, and none that was in the
    -- one before. Take out of a list what you don't want
    MISSION         = true,             -- false: there is none, the red skill only needs his weapons
    MISSION_MOVE    = { "run", "walk", "jump", "switch", "still" },                     -- run or walk so many metres, jump, press SWITCH (he pulls out another weapon), stand still so many seconds in one go
    MISSION_SKILL   = { "s1", "s2", "s3", "yellow", "weapon", "weapons" },              -- use the green, dark blue, light blue or yellow skill, land hits with one certain weapon, strike with so many different ones
    MISSION_FIGHT   = { "kill", "hit", "combo", "killwith", "marked", "both", "unhurt" },       -- kill, land hits, land hits in a row without being hit, kill with one certain weapon, kill the one with his mark,
                                                                                        -- hit two at once, kill without being hit (when something hits him he begins again)
    -- how much of each, at least and at most
    MISSION_MANY    = { run = { 40, 80 }, walk = { 20, 40 }, jump = { 3, 6 }, switch = { 2, 4 }, still = { 5, 9 }, s1 = { 1, 3 }, s2 = { 1, 2 }, s3 = { 1, 2 }, yellow = { 1, 2 }, weapon = { 2, 4 }, weapons = { 4, 7 },
                        kill = { 1, 2 }, hit = { 8, 16 }, combo = { 6, 12 }, killwith = { 1, 1 }, marked = { 1, 1 }, both = { 1, 2 }, unhurt = { 1, 2 } },
    MISSION_PLAIN   = { "run", "s1", "kill" },              -- these three stand on the card in the save, with the least of each. Should your game not let the script write on the card, it is always this one
    -- TWO OF HIS PRESCRIPTS ARE SECRET. When he has cleared so many normal ones the next one is one of them (as long as he doesn't have its weapon yet): its card is red and shows its name. It counts like a
    -- normal one, and when it is done he has a secret weapon as well: from then on SWITCH reaches it, after the scythe. { name, weapon, what he has to do: { what, how much of it, with which weapon } }
    --   both: hit two at once; again: use the same skill as the last time; nonstop: run so many metres without stopping; ram: run right into somebody
    SECRET_AFTER    = 2,
    SECRET          = {
        { name = "SAIKAI",        gear = "clone",  { "both", 3 },      { "again", 2 }, { "kill", 2 } },
        { name = "NURTURING WAY", gear = "bike",   { "nonstop", 200 }, { "ram", 3 },   { "killwith", 1, 8 } },
    },
    NONSTOP_PAUSE   = 0.45,             -- s: so long he may be slower (he turns round) and it still counts as running on
    RAM_SPEED       = 7.0,              -- m/s: from this speed on he knocks somebody over by running into them (only while a prescript asks for it)
    MISSION_AFTER   = { 1.5, 5 },       -- s: the first one comes so long after he appeared, the next one so long after he has used the red skill
    MISSION_AT_ONCE = 0.3,              -- s: two different ones that are hit within so short a time have been hit at once
    MISSION_PATIENCE = 45,              -- s: AUTO only: when none of its lines gets any further for so long (he is alone with one, say, and shall hit two at once) he asks for another one. 0 = never
    MISSION_LATE    = 3,                -- s: he takes the handle out for it and looks at it. When he finds no time for that, it comes by itself so much later
    KILL_DEALT      = 250,              -- killed is whoever is dead or gone soon after he hit it. If the game never tells how healthy it is: whoever got so much damage from him
    -- THE POWER BOOST: from the moment the prescript is done until he has used the red skill
    BOOST_SPEED     = 1.22,             -- he attacks so much quicker,
    BOOST_DAMAGE    = 1.25,             -- everything hurts so much more,
    BOOST_NEXT      = 0.10,             -- the next weapon comes this soon after a blow (instead of NEXT_AFTER),
    BOOST_CUTS      = 2,                -- and behind every blow so many further cuts go across whoever he hit, from other sides (0 = none),
    BOOST_SHARE     = 0.25,             -- ...each of them hurts so much of what the blow itself did
    SPEED           = 1.30,             -- everything he does with a weapon, quicker or slower
    SEEK            = 16,               -- so far he looks for a target
    MARK_EVERY      = 10,               -- s: his mark goes on to the next living by itself, so often (0: it stays where it is until that one is dead or gone)
    MARK_PULL       = 1.0,              -- he goes for whoever is nearest; the one with his mark comes first when it is at most so many metres further away (0 = the mark means nothing)
    COOLDOWN        = 0.12,             -- after the last attack of a row
    RUN_IN          = 34,               -- how fast he shoots at his target (metres a second)
    SIDES           = 0.45,             -- so often he is on the other side of his target for the next attack
    HITS_FRIENDS    = true,             -- whoever stands in the way of a weapon is hit too, not only his target
    -- HIS GOLDEN FORM: at 0 health he goes down on one knee and stands up again in golden fire
    GOLDEN_FORM     = true,             -- false: there is none, he falls the first time
    START_GOLDEN    = false,            -- he is in it from the start
    HEALTH_GOLDEN   = 5000,             -- his health in it
    CHANGE          = { 0.38, 1.30, 1.60, 0.75, 0.55 }, -- on the way there he bends under the last hit, looks at the golden handle like at a watch, his face changes behind a curtain of smoke, the fire bursts out of him, he lowers his arms (seconds)
    CHANGE_NEAR     = { 1.02, 0.72 },           -- how near the camera comes meanwhile (half the height it shows, in metres): while he looks at the handle, while his face changes
    CHANGE_PUSH     = { 3.4, 5.0, 3.2 },        -- whoever is so near when the fire bursts out is thrown back: how far off, how fast away from him, how fast up
    GOLDEN_SPEED    = 1.25,             -- he attacks so much quicker in it
    GOLDEN_DAMAGE   = 1.25,             -- everything hurts so much more
    -- the red skill in it
    GOLDEN_HITS     = 8,                -- so many quick attacks...
    GOLDEN_RUSH     = 1.40,             -- ...this quick
    LAST_STANDS     = 1.35,             -- after the last cut he stands there with his back to it: so many seconds
    GOLDEN_FLURRY   = 5,                -- then the scythe goes round so many times
    GOLDEN_LAST     = 420,              -- the damage of the last cut
    GOLDEN_WIDE     = 9,                -- so far to both sides the last cut goes
    GOLDEN_BLUE     = { 0.74, 0.94, 1.0 },      -- the colour of all cuts in it: so they flash up...
    GOLDEN_DEEP     = { 0.20, 0.42, 1.0 },      -- ...and so they go out
    WEAPON_BLUE     = { 0.72, 0.86, 1.25 },     -- ...and of the liquid
    GOLDEN_FAR      = 9,                -- he goes for everybody who is so near to him or to the one with his mark
    -- HIS TWO AURAS. Gold: always in his golden form. Black: only while the red skill is ready
    FLAMES          = 1.0,              -- how high the golden light rises (0 = none)
    BLACK           = 1.0,              -- how strong the black aura is (0 = none)
    GOLDEN_NIGHT    = 0.88,             -- in the red skill of his golden form, and only there, the world round him gets dark, so that his light shines: how dark (0 = as bright as always, 1 = black)
    GOLDEN_SHADE    = 0.30,             -- in the red skill of it he strikes as a dark shape before his own light: how much of his colours is left (1 = all)
    RING_LIGHT      = true,             -- ...and round every weapon of it run three golden rings of light (true / false)
    RING_OUT        = 0.22, RING_TURN = 0.26,               -- s: until they have run from the handle to their place on the weapon; for the white-hot points to go round the blade once
    RING_FLARE      = 0.8,              -- so much wider do they get when the weapon strikes
    GLOW_LIGHT      = 0.35,             -- one of the game's own lamps, hidden in him, lights up what is near him in his golden form (0 = off)
    GLOW_COLOR      = { 1.00, 0.67, 0.36 },     -- its colour. (Both are stored in the save itself when it is built: changing them here alone does nothing)
    GLOW_SHAKE      = 0.02,             -- ...and trembles a little
    -- HOW HIS HITS LOOK
    DARK            = 0.50,             -- only in the red skill the map behind everybody gets dark, so that the light of his weapons stands out (0 = never, 1 = black)
    DARK_ORDER      = -30,
    WHOLE_ORDER     = 6450,             -- the picture over the whole screen (the black and the white of his last cut): in front of all his other ones
    PUNCH           = 1.0,              -- at every hit the camera jumps nearer and glides back (0 = never, 0.5 = half as much, 1 = as I made it)
    PUNCH_NEAR      = { 1.28, 1.48, 1.16 },     -- ...so much nearer: a usual hit, a hard one, the quick ones of the red skill in his golden form
    PUNCH_BACK      = 0.22,             -- ...and back in so many seconds
    WHIRL           = 0.95,             -- how big the whirl of ink round his waist is
    STEP_IN         = 1.05,             -- he gets ready this far (metres) from where he strikes, stands quite still, and then he is there in a blink
    HOP             = 0.16,             -- how high he hops when he steps back for it
    LAST_TURNED     = 50,               -- how steep the last cut goes across the screen (degrees)
    -- HIS MARK
    MARK_ON         = true,
    MARK_SIZE       = 0.52,

    -- HIS SECRET WEAPONS. SWITCH reaches them after his nine weapons, as soon as he has them
    OWN             = { clone = false, bike = false },       -- true: he has it from the start
    -- SAIKAI: HIS CLONE, made of the black liquid. It copies every one of his moves, flipped: at rest it stands at his back, in a fight it strikes from the other side of his target
    TWIN_DAMAGE     = 0.5,              -- so much of his damage each of its own blows does (0 = it is only to be seen)
    TWIN_BACK       = 0.74,             -- metres between the two while they stand back to back
    TWIN_FORM       = { 0.50, 0.14 },   -- s: so long it takes to rise out of its puddle: in peace, in the middle of a fight
    TWIN_MELT       = { 0.32, 0.06 },   -- s: and to melt
    TWIN_WAIT       = 0.28,             -- s: he has stood still for so long: it comes back to his back
    TWIN_FAR        = 9,                -- m: when he walks off it walks the other way; so far away from him it melts
    TWIN_JUMP       = 1.3,              -- m: his target has flown further than that: it melts and comes up again there. Nearer than that it glides over
    TWIN_GLIDE      = 24,               -- metres a second
    TWIN_COLOR      = { 0.42, 0.45, 0.62 },               -- its weapons are his, but as dark as ink
    TWIN_DRIP       = 0.40,             -- s: about so often a drop falls off it
    -- NURTURING WAY: HIS MOTORCYCLE. The golden handle pours it out under him and is then plugged into its flank: the black liquid is its fuel, and it leaks everywhere. The joystick drives it. He whips
    -- by himself whoever he passes, and whoever stands in its way is run over. As long as he sits on it he cannot use his skills: SWITCH, and he gets off
    BIKE_SPEED      = { 10, 17 },       -- metres a second: as usual, with RUN on
    BIKE_GAIN       = 28, BIKE_BRAKE = 46, BIKE_ROLL = 17,       -- how quickly it gets faster, brakes when you steer the other way, rolls out when you let go (metres a second in each second)
    BIKE_TURN       = 0.22,             -- it needs so long to turn round
    BIKE_FORM       = 0.66, BIKE_MELT = 0.46,        -- so long until it stands there and he sits on it; until it is gone again
    BIKE_LEAN       = 1.0,              -- how much its front comes up when it shoots off and goes down when it brakes (0 = not at all)
    BIKE_RAM        = { 5, 12, 4.0, 80 },            -- whoever is in its way is run over from this speed on; the damage: so much, and so much more for every metre a second, so much at most
    BIKE_THROW      = { 0.80, 0.16, 3.0 },           -- ...they fly off: along its way (x its speed), up (x its speed, and so much more)
    BIKE_WHIP       = true,             -- he whips by himself whoever is within the whip's reach
    BIKE_WHIP_GAP   = 0.10,             -- ...so long between two lashes when there is somebody else (or the same one) to whip
    BIKE_LASHES     = { front = { 20, 22, 23, 24 }, rear = { 21, 25 } },        -- his moves on it, they take turns: forward over his head like a lasso, up from below, two across, caught and dragged along and thrown; to the rear over his head, to the rear past his leg
    BIKE_LEAK       = { 0.17, 0.07 },   -- the leaking liquid moves so often: while it stands, while it drives
    BIKE_DRIP       = { 0.34, 0.09 },   -- ...and lets a drop fall so often
    BIKE_POOL       = 1.15,             -- the pool under it when it stands: how wide (metres to each side, 0 = none)
    BIKE_CAMERA     = true,             -- your camera goes along with it, if you were watching him. When you move it yourself it leaves you alone for a moment
    BIKE_SOUND      = 0.55,             -- how loud its engine is (0 = you don't hear it)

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
    -- THE WOUND ON HIS OWN FACE bleeds a little, in both forms: a thin run of blood down to his chin, and now and then a drop falls from there
    WOUND_BLEEDS    = true,
    WOUND_DROP      = { { 1.0, 2.0 }, { 0.5, 1.1 } },   -- a drop every so many seconds (from, to): in his first form, in his golden form (there the burn is worse)
    WOUND_WIDE      = { 1, 1.25 },      -- how wide the run is, in the two forms
    WOUND_BIG       = { 1.2, 1.4 },     -- how big a drop is (1 = 2 of his pixels wide)
    WOUND_SPLASH    = { 0.7, 0.4 },     -- so many seconds it can be seen on the ground

    -- AUTO: he fights on his own
    START_AUTO      = false,
    AUTO_SEEK       = 24,
    AUTO_WAIT       = { 0.25, 0.6 },     -- he stands before his target and only looks at it for so long
    AUTO_FAR        = 3.2,              -- he walks until he is so near, the rest is one dash
    AUTO_CHASE      = 1.4,              -- he walks after somebody for so long at most, then he is simply there
    AUTO_ROW        = { "green", "darkblue", "yellow", "lightblue", "red" },      -- the skills he uses, one after the other, then from the beginning
    AUTO_RUN        = 9,                -- further away than this he runs
    WANDER_SPEED    = 1.6,

    -- HEALTH
    HEALTH          = 5000,             -- (in his golden form: HEALTH_GOLDEN)
    REGEN           = 0,                -- health back each second when nothing hit him for 4 seconds
    DAMAGE_TAKEN    = 1.0, HIT_MOST = 400,
    HIT_LEAST       = 6,                -- a hit that the game gives no damage for counts as this much
    HIT_IGNORE      = 0.8,              -- less than this is no hit
    HIT_TOUCH       = 8,                -- damage while something slow only leans on him counts from this much
    HIT_RUN         = 25,               -- ...and this hard while he runs into them
    DASH_SAFE       = 0.22,             -- s: right after he shot along somewhere nothing counts, and then for a moment only what hurts at least HIT_RUN (small bumps are his own doing)
    HURT_BLUNT      = true,             -- fists, bats, hammers, thrown and falling things hurt him too
    BLUNT_DAMAGE    = 2.0,              -- x how fast it came at him x its weight
    BLUNT_SPEED     = 4, BLUNT_SLOW = 2.5, BLUNT_FAST = 25, BLUNT_HEAVY = { 0.7, 12 },
    BLUNT_GAP       = 0.3, BLUNT_MINE = 0.9, BLUNT_LOOK = { 3.2, 8 }, BLUNT_LOOKS = 4, BLUNT_SUDDEN = 10,
    BLUNT_NOT       = { "bullet", "pellet", "laserbeam" },
    BLUNT_TOOLS     = { "saw", "drill", "grind" },
    HURT_FLASH      = 0.22, HURT_RED = { 1.0, 0.36, 0.32 },
    HURT_TIME       = 0.42,             -- so long he leans back with a hand over his face, one still picture
    HURT_LEAST      = 4,                -- (only a hit that hurts so much)
    HURT_AGAIN      = 0.5,              -- (under constant fire he is himself again for so long between two of them)
    FALL            = { 0.34, 0.42 },   -- at 0 health: he sways for so long, then he needs so long to fall on his back
    POOL            = 1.55,             -- the pool of ink that runs out under him: how wide (metres to each side, 0 = none)
    REVIVE_AFTER    = 1.4,              -- lying on the ground: after so long any button brings him back
    REVIVE_TIME     = 0,                -- more than 0: he comes back by himself after so many seconds

    -- HOW HE MOVES (pixels of his drawing, degrees)
    LOOK            = 0.85,             -- how much his head stays upright when he bends
    BENT            = 24,               -- a knee or an elbow that is bent more than this comes to a sharp corner
    SHOULDER        = { 6, 4, 5 },      -- his shoulder is not nailed to his chest: so far it slides forward, back and up when he moves his arm
    IDLE_EVERY      = { 5, 10 },        -- now and then, when he only stands there, he lowers or lifts his head a little

    -- EFFECTS
    COPY_ALPHA      = 0.50, FADE = 0.34,        -- the pale ghosts he leaves behind when he shoots off: how clear, and how long
    COPY_INK        = { 0.78, 0.92, 1.0 }, COPY_BLUE = { 0.62, 0.82, 1.0 },          -- their colour, normally and in his golden form
    NIGHT           = 0.80,             -- how dark it gets for the last cut
    HIT_STOP        = 1.15,             -- how much of the moment in which everything stands still when he hits
    SHAKE_ON        = true,
    SHAKE           = 1.0,              -- how much the camera trembles when he hits (0 = not at all)
    KICK            = 1.0,              -- how far a big hit pushes the camera along the cut (0 = not at all)
    CAMERA          = true,             -- the camera goes nearer for the last cut (false: it stays where you have it)
    CAMERA_ALONG    = 0.95,             -- a skill can carry him far away: when he is further from the middle of your screen than this (1 = half the height of the screen) your camera goes after him.
                                        -- Only while he attacks and only if you were watching him; when you move it yourself it is yours again (0 = it never goes along)

    -- SOUND: hidden synthesizers. Struck and torn steel, the hiss of the air, the gurgle of the liquid, a dry knock for every number he says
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
        -- a dry tick (your buttons); the next number: a knock and a small golden ring
        tick     = { "square",   { 2.30, 1.70 },       62, 0.001, 0.007, 0.020 },
        tock     = { "square",   { 2.99, 2.24, 1.50 }, 95, 0.001, 0.014, 0.070 },
        coin     = { "square",   { 2.99, 2.67 },       60, 0.001, 0.040, 0.420, 0.03, 0, 0, 0.02 },
        -- the golden handle: two notes (a new prescript), three short high beeps (it is done)
        ping     = { "square",   { 2.24, 2.24 },       84, 0.001, 0.050, 0.030 },
        ping2    = { "square",   { 2.99, 2.99 },       84, 0.001, 0.070, 0.050, 0.10 },
        beep     = { "square",   { 2.99, 2.99, 2.24 }, 100, 0.001, 0.050, 0.020 },
        beep2    = { "square",   { 2.99, 2.99, 2.24 }, 100, 0.001, 0.050, 0.020, 0.13 },
        beep3    = { "square",   { 2.99, 2.99, 2.24 }, 100, 0.001, 0.150, 0.080, 0.26 },
        -- the liquid: it gurgles out of the handle, snaps tight, and is swallowed again
        gurgle   = { "triangle", { 0.62, 0.50, 0.40 }, 95, 0.020, 0.120, 0.060, 0, 0.85, 70, 0.55 },
        slosh    = { "noise",    3,                    70, 0.030, 0.060, 0.080, 0, 0.70, 55 },
        tight    = { "noise",    5,                   100, 0.001, 0.012, 0.045 },
        gulp     = { "triangle", { 0.80, 0.60 },       80, 0.010, 0.050, 0.060, 0.02, 0.60, 48, 0.50 },
        chain    = { "square",   { 2.83, 2.24 },       44, 0.001, 0.006, 0.034, 0.04 },
        clink    = { "square",   { 2.99, 2.52 },       66, 0.001, 0.010, 0.150, 0, 0, 0, 0.02 },
        cloth    = { "noise",    2,                    44, 0.020, 0.030, 0.050, 0, 0.40, 60 },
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
        -- his motorcycle: one stroke of the engine and the next, standing and at speed; it roars up; its tyres on the ground; a body against its front
        motor    = { "square",   { 0.40, 0.31, 0.62 }, 100, 0.002, 0.030, 0.050, 0, 0, 0, 0.30 },
        motor2   = { "square",   { 0.34, 0.27, 0.52 }, 86, 0.002, 0.026, 0.046, 0, 0, 0, 0.34 },
        motor3   = { "square",   { 0.62, 0.47, 0.94 }, 100, 0.002, 0.026, 0.040, 0, 0, 0, 0.32 },
        motor4   = { "square",   { 0.78, 0.58, 1.18 }, 100, 0.002, 0.024, 0.036, 0, 0, 0, 0.34 },
        rev      = { "square",   { 0.50, 0.42, 0.75 }, 100, 0.004, 0.160, 0.120, 0, 0.75, 34, 0.42 },
        rev2     = { "noise",    3,                    70, 0.020, 0.140, 0.180, 0, 0.60, 34 },
        skid     = { "noise",    4,                    90, 0.010, 0.120, 0.160, 0, 0.55, 120 },
        crash    = { "square",   { 0.84, 0.63, 0.47 }, 100, 0.001, 0.050, 0.160, 0, 0, 0, 0.30 },
        -- the golden handle ticks like a watch; the smoke
        clock1   = { "square",   { 2.67, 2.00, 1.33 }, 100, 0.001, 0.008, 0.045 },
        clock2   = { "noise",    3,                   90, 0.001, 0.006, 0.024 },
        clock3   = { "square",   { 2.00, 1.50, 1.00 }, 100, 0.001, 0.008, 0.055 },
        sizzle   = { "noise",    3,                   90, 0.004, 0.120, 0.360, 0, 0.90, 170 },
        hiss     = { "noise",    6,                   90, 0.150, 0.220, 0.500, 0, 0.30, 13 },
        hiss2    = { "noise",    5,                   70, 0.120, 0.120, 0.800, 0, 0.25, 9 },
    },
    CUE_JITTER   = 0.05,                -- every time a little lower, by up to this much
    CUE_STEP     = { "step", "heel" }, CUE_RUN = { "step2" }, CUE_JUMP = { "swish" }, CUE_LAND = { "thud", "step2" },
    CUE_COUNT    = { "tock", "coin" },                                          -- the next number
    CUE_MISSION  = { "ping", "ping2" }, CUE_LINE = { "tock", "ping2" }, CUE_CLEAR = { "beep", "beep2", "beep3" },      -- a new prescript; one of its three things is done; all of them are done
    CUE_SECRET   = { "beep3", "void", "ping" }, CUE_GEAR = { "gurgle", "gather", "chain", "ring" },                    -- a secret prescript; he gets the secret weapon of it
    CUE_SWITCH   = { "tick", "chain" },
    CUE_WATCH    = { { "clock1", "clock2" }, { "clock3", "clock2" } }, CUE_OPEN = { "clink", "chain", "coin" },        -- the handle ticks like a watch: tick, tock; and he holds it up
    CUE_SMOKE    = { "sizzle", "hiss", "weight2" }, CUE_LIFT = { "hiss2" },            -- the smoke closes over his face; it lifts again
    CUE_REACH    = { "cloth" }, CUE_TAKE = { "clink", "chain", "chain2" }, CUE_PUT = { "chain", "cloth", "clink" },      -- the golden handle: his hand at the pocket, out of it, back into it
    CUE_POUR     = { "gurgle", "slosh", "chain" }, CUE_TIGHT = { "tight", "chain2" }, CUE_MELT = { "gulp" },
    CUE_GO       = { "close", "swish2" }, CUE_GONE = { "close", "gulp" }, CUE_THERE = { "snap", "snap2" },
    CUE_BITE     = { "shred", "weight", "weight2", "rip" }, CUE_SLAM = { "long1", "weight", "weight2", "hack" }, CUE_FINISH = { "bang", "weight2", "quake", "weight", "hack" },
    CUE_SWING    = {                    -- the sound of each move (the numbers of MOVES)
        { "crack", "shred3", "tear" }, { "whip", "steel2", "swish" }, { "needle", "crack" }, { "whip", "long1", "swish2" }, { "needle", "tear", "swish2" }, { "swish2", "whip", "tear" },
        { "whip", "weight2", "swish2", "quake" }, { "lash", "lash2", "chain", "swish" }, { "shred4", "steel2", "swish2" }, { "whip", "steel1", "swish" }, { "bolt", "steel1", "tear" },
    },
    CUE_HAMMER   = { "bang", "quake", "weight2", "weight", "hack" }, CUE_PULL = { "chain", "chain2", "swish" },
    CUE_BOLT     = { "bolt", "bolt2" },
    CUE_TWIN     = { "gurgle", "slosh", "tight" }, CUE_TWIN_QUICK = { "tight" }, CUE_TWIN_GONE = { "gulp" },
    CUE_BIKE     = { "gurgle", "slosh", "rev" }, CUE_PLUG = { "clink", "chain", "weight2" }, CUE_OFF = { "gulp", "slosh", "chain" }, CUE_REV = { "rev", "rev2" }, CUE_SKID = { "skid", "rev2" }, CUE_RAM = { "crash", "weight2", "rip" },
    CUE_MOTOR    = { { "motor" }, { "motor2" }, { "motor3" }, { "motor4" } },         -- the strokes of the engine: standing (one and the other), driving, at full speed
    CUE_HURT     = { "weight", "rip", "crack" },
    CUE_WAKE     = { "gather", "gold", "heart", "heart2" }, CUE_FLARE = { "roar", "long1", "weight2" }, CUE_ROUND = { "shred4", "steel2", "swish" },
    CUE_HIGH     = { "ring", "hum" }, CUE_DARK = { "void" }, CUE_LAST = { "long1", "shred3", "shred4", "weight", "hack", "tail" },
    CUE_DOWN     = { "weight", "rip", "crack", "spray", "heart2" }, CUE_FALL = { "weight2", "weight", "hack", "thud", "rip", "tail" }, CUE_BACK = { "snap", "gold" },
    CUE_BUTTON   = { "tick", "chain" }, CUE_LOCKED = { "heel", "cloth" },       -- (locked: the gray button)
    CUE_READY    = { "gather", "void", "heart", "heart2" }, CUE_SHOT = { "close", "swish2" }, CUE_WHITE = { "quake", "weight2", "tail" },          -- the black aura bursts out of him; the end of the last attack

    -- HIS PICTURES in the save: { piece, picture, drawing order }. The higher the number, the further in front
    -- (a second number: his far forearm in front of his chest, his upper arm behind his hand when that one is at his breast pocket, or a weapon behind his head; a third one: the golden handle in the
    -- flank of his motorcycle)
    -- head_m = the other side of his face: he looks to the left. chest_in = his chest while the golden handle is in its pocket. turned, half, rear = his whole trunk for his attacks: half turned to you, half
    -- turned away, from behind; pad, pad_far = his two shoulders then; nape = the back of his head
    PIECES = {
        { "hand_far", "hand_far", 5660, 5820 }, { "palm", "palm", 5661, 5821 }, { "elbow_far", "elbow_far", 5662, 5822 }, { "fore_far", "fore_far", 5665, 5825 }, { "grip", "grip", 5668, 5852 }, { "arm_far", "arm_far", 5670 },
        { "foot_far", "foot_far", 5675 }, { "knee_far", "knee_far", 5677 }, { "shin_far", "shin_far", 5680 }, { "thigh_far", "thigh_far", 5685 },
        { "foot", "foot", 5730 }, { "knee", "knee", 5732 }, { "shin", "shin", 5735 }, { "thigh", "thigh", 5740 }, { "waist", "waist", 5745 }, { "belly", "belly", 5750 },
        { "chest_in", "chest_in", 5776 }, { "chest", "chest", 5777 }, { "handle", "handle", 5850, 5667, 5712 }, { "hand", "hand", 5855, 5728 }, { "elbow", "elbow", 5857 }, { "fore", "fore", 5860 }, { "arm", "arm", 5865, 5845 },
        { "back", "back", 5779 }, { "back_low", "back_low", 5775 },      -- (all of him but his head, seen from behind, at the end of his last attack; in two halves, because it is too high for one holder)
        -- his head, and the burnt side of it (when he looks to the left); in his golden form the burn is worse and his hair gets grey (head2, head2_m)
        { "head", "head", 5766 }, { "head2", "head2", 5767 }, { "head_m", "head_m", 5768 }, { "head2_m", "head2_m", 5769 }, { "nape", "nape", 5870 }, { "trickle", "trickle", 5770 },   -- (trickle: the blood that runs out of the wound on it)
        { "turned", "turned", 5771 }, { "half", "half", 5772 }, { "rear", "rear", 5773 }, { "pad_far", "pad_far", 5774, 5671 }, { "pad", "pad", 5778 },
    },
    -- the effects: { name, picture, drawing order of the first one (each further one 10 more), how many }
    FX = {
        { "night", "night", 5400, 1 }, { "floor", "night", 5401, 1 }, { "disc", "disc", 5410, 1 }, { "ringB", "ringB", 5420, 1 }, { "smoke", "smoke", 5430, 2 },
        -- his two auras, all of them behind him: the dark world, the ink on the ground, the black ribbons, needles and rays, the eight moments of the golden light, the light at his feet
        { "dusk", "dusk", 5398, 1 }, { "under", "under", 5399, 1 }, { "creep1", "creep1", 5402, 1 }, { "creep2", "creep2", 5403, 1 }, { "silk1", "silk1", 5404, 2 }, { "silk2", "silk2", 5405, 2 }, { "silk3", "silk3", 5406, 2 },
        { "thorn", "thorn", 5407, 1 }, { "rays", "rays", 5441, 1 },
        { "aura1", "aura1", 5442, 1 }, { "aura2", "aura2", 5443, 1 }, { "aura3", "aura3", 5444, 1 }, { "aura4", "aura4", 5445, 1 }, { "aura5", "aura5", 5446, 1 }, { "aura6", "aura6", 5447, 1 }, { "aura7", "aura7", 5448, 1 },
        { "aura8", "aura8", 5449, 1 }, { "foot1", "foot1", 5457, 1 }, { "foot2", "foot2", 5458, 1 },
        { "c_run", "c_run", 5460, 3 }, { "wind", "wind", 5491, 1 }, { "whirlB", "whirlB", 5510, 1 }, { "pain", "pain", 5520, 1 },
        { "cutK", "cutK", 5530, 1 }, { "rib1", "rib1", 6000, 1 }, { "whirlF", "whirlF", 6020, 1 }, { "flakes", "flakes", 6030, 2 },
        { "blood", "blood", 6050, 3 }, { "drip", "drip", 5781, 1, 5764 }, { "gore1", "gore1", 6131, 1 }, { "gore2", "gore2", 6132, 1 }, { "gore3", "gore3", 6133, 1 }, { "gore4", "gore4", 6134, 1 },
        { "veil1", "veil1", 5991, 1 }, { "veil2", "veil2", 5990, 1 }, { "veil3", "veil3", 5989, 1 }, { "veil4", "veil4", 5988, 1 }, { "veil5", "veil5", 5987, 1 },         -- (the curtain of smoke, in front of him)
        { "ringF", "ringF", 6140, 1 }, { "shock", "shock", 6150, 2 },
        -- (the big lights and the chips of light lie behind him and his weapon, so that both stand out dark against them)
        { "cutM", "cutM", 5550, 1 }, { "blast", "blast", 5570, 1 }, { "split", "split", 5580, 1 }, { "jab", "jab", 5784, 3 }, { "thrust", "thrust", 5590, 2 }, { "cutA", "cutA", 5610, 2 }, { "cutB", "cutB", 5630, 1 },
        { "bolt", "bolt", 5640, 1 }, { "sparks", "sparks", 6220, 2 }, { "glow", "glow", 5475, 1 }, { "needle", "needle", 6260, 2 }, { "star", "star", 6280, 2 },
        { "mark", "mark", 6300, 1 }, { "giant", "giant", 6310, 1 },
        { "say1", "say1", 6320, 1 }, { "say2", "say2", 6330, 1 }, { "say3", "say3", 6340, 1 }, { "say4", "say4", 6350, 1 }, { "say5", "say5", 6360, 1 }, { "say6", "say6", 6370, 1 }, { "say7", "say7", 6380, 1 }, { "say8", "say8", 6390, 1 },
        { "say9", "say9", 6400, 1 }, { "say10", "say10", 6410, 1 }, { "say11", "say11", 6420, 1 },       -- (10 and 11: CLEAR_ and PRESCRIPT_, on the little screen over his golden handle)
        -- his weapons (w8e = the whip stretched out). They lie in front of his body, behind the handle and his fingers (the second number: behind his trunk and his head)
        { "w1d", "w1d", 5783, 1, 5751 }, { "w2d", "w2d", 5787, 1, 5752 }, { "w3d", "w3d", 5791, 1, 5753 }, { "w4d", "w4d", 5795, 1, 5754 }, { "w5d", "w5d", 5799, 1, 5755 },
        { "w6d", "w6d", 5803, 1, 5758 }, { "w7d", "w7d", 5807, 1, 5762 }, { "w8d", "w8d", 5811, 1, 5756 }, { "w8e", "w8e", 5812, 1, 5757 }, { "w9d", "w9d", 5816, 1, 5765 },
        -- WHAT HE ONLY NEEDS LATER, from here to the end of the list (LATE_FROM): he takes these over when he has been there for a moment, two at a time
        -- his motorcycle, between his two legs: the liquid that blows off behind it, its wheels, its rear and its front half (it is too long for one holder), the liquid that leaks out of it
        { "blow1", "blow1", 5690, 1 }, { "blow2", "blow2", 5691, 1 }, { "blow3", "blow3", 5692, 1 }, { "wheel", "wheel", 5695, 2 }, { "bike_r", "bike_r", 5710, 1 }, { "bike_f", "bike_f", 5711, 1 },
        { "leak1", "leak1", 5714, 1 }, { "leak2", "leak2", 5715, 1 }, { "leak3", "leak3", 5716, 1 }, { "leak4", "leak4", 5717, 1 },
        -- the ring of light round his weapons, four moments of it: its rear half (b) behind the blade, its front half (f) in front of it
        { "halo1b", "halo1b", 5746, 1 }, { "halo2b", "halo2b", 5747, 1 }, { "halo3b", "halo3b", 5748, 1 }, { "halo4b", "halo4b", 5749, 1 },
        -- HIS CLONE, behind him: its puddle, its cuts and its stab, its body from the back to the front (the second number: his other arm lies in front of his chest, his hand is in his pocket), its weapons
        -- (the same pictures as his), its handle, its hand and arm in front of them
        { "c_pool", "c_pool", 5529, 1 }, { "cutC", "cutC", 5511, 2 }, { "stabC", "stabC", 5512, 1 },
        { "c_hand_far", "c_hand_far", 5531, 1, 5548 }, { "c_fore_far", "c_fore_far", 5532, 1, 5547 }, { "c_arm_far", "c_arm_far", 5533, 1 }, { "c_foot_far", "c_foot_far", 5534, 1 },
        { "c_shin_far", "c_shin_far", 5535, 1 }, { "c_thigh_far", "c_thigh_far", 5536, 1 }, { "c_foot", "c_foot", 5538, 1 }, { "c_shin", "c_shin", 5539, 1 }, { "c_thigh", "c_thigh", 5540, 1 },
        { "c_waist", "c_waist", 5541, 1 }, { "c_belly", "c_belly", 5542, 1 }, { "c_head", "c_head", 5543, 1 }, { "c_chest", "c_chest", 5544, 1 }, { "c_trunk", "c_trunk", 5545, 1 },
        { "v1d", "w1d", 5551, 1 }, { "v2d", "w2d", 5552, 1 }, { "v3d", "w3d", 5553, 1 }, { "v4d", "w4d", 5554, 1 }, { "v5d", "w5d", 5555, 1 }, { "v6d", "w6d", 5556, 1 }, { "v7d", "w7d", 5557, 1 },
        { "v8d", "w8d", 5558, 1 }, { "v8e", "w8e", 5559, 1 }, { "v9d", "w9d", 5561, 1 },
        { "c_handle", "c_handle", 5562, 1 }, { "c_hand", "c_hand", 5563, 1, 5537 }, { "c_fore", "c_fore", 5564, 1 }, { "c_arm", "c_arm", 5565, 1 },
        { "halo1f", "halo1f", 5827, 1 }, { "halo2f", "halo2f", 5828, 1 }, { "halo3f", "halo3f", 5829, 1 }, { "halo4f", "halo4f", 5830, 1 },
    },

    -- THE BLOCKS he consists of for the game (hidden)
    WALKER_INPUT    = "walker", SPARE_INPUT = "spare", CHIP_INPUT = "self_chip", LAMP_INPUT = "lamp",
    PAD_INPUTS      = { "pad", "pad2", "pad3", "pad4", "pad5" }, -- your panel is made of five (tools/layout.py says what is on which: 1 the joystick and the skills, 2 the small buttons, 3 the debug window, 4 the card of his prescript, 5 the flames and the gray skills)
    PAD_ON          = { 0.5, 6, 2.0 },                   -- he switches all five on by himself: every so many seconds, so often; from then on he asks one of them every so many seconds, and switches it on again if it is off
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
    -- YOUR SCREEN: every piece of the panel and its name there (tools/layout.py says where it is). The skills have a second set of pictures for his golden form (... 2); gray: the red one while it is locked;
    -- ... _g: the others in gray, while he sits on his motorcycle; fire: the flames behind the red one when it is ready; card, line, cleared: his prescript (scard, sline, scleared: a secret one); use1 to bike:
    -- the debug window
    BUTTONS         = { "green", "darkblue", "lightblue", "red", "gray", "green2", "darkblue2", "lightblue2", "red2", "gray2", "yellow", "run", "switch", "mission", "jump", "auto", "debug",
                        "green_g", "darkblue_g", "lightblue_g", "yellow_g", "green2_g", "darkblue2_g", "lightblue2_g",
                        "fire1", "fire2", "fire3", "card", "line1", "line2", "line3", "cleared", "scard", "sline1", "sline2", "sline3", "scleared", "use1", "use2", "use3", "use4", "use5", "use6", "use7", "use8", "use9", "todo", "done", "form1", "form2", "clone", "bike" },
    BUTTON_NAMES    = { green = "GREEN", darkblue = "DARK BLUE", lightblue = "LIGHT BLUE", red = "RED", gray = "GRAY", green2 = "GREEN 2", darkblue2 = "DARK BLUE 2", lightblue2 = "LIGHT BLUE 2", red2 = "RED 2",
                        gray2 = "GRAY 2", yellow = "YELLOW", run = "RUN", switch = "SWITCH", mission = "PRESCRIPT", jump = "JUMP", auto = "AUTO", debug = "DEBUG",
                        green_g = "GREEN GRAY", darkblue_g = "DARK BLUE GRAY", lightblue_g = "LIGHT BLUE GRAY", yellow_g = "YELLOW GRAY", green2_g = "GREEN 2 GRAY", darkblue2_g = "DARK BLUE 2 GRAY", lightblue2_g = "LIGHT BLUE 2 GRAY",
                        fire1 = "FIRE 1", fire2 = "FIRE 2", fire3 = "FIRE 3", card = "CARD", line1 = "LINE 1", line2 = "LINE 2", line3 = "LINE 3", cleared = "CLEARED",
                        scard = "SECRET CARD", sline1 = "SECRET LINE 1", sline2 = "SECRET LINE 2", sline3 = "SECRET LINE 3", scleared = "SECRET CLEARED",
                        use1 = "USE 1", use2 = "USE 2", use3 = "USE 3", use4 = "USE 4", use5 = "USE 5", use6 = "USE 6", use7 = "USE 7", use8 = "USE 8", use9 = "USE 9",
                        todo = "NOT DONE", done = "DONE", form1 = "PHASE 1", form2 = "PHASE 2", clone = "CLONE", bike = "BIKE" },
    START_DEBUG     = false,            -- the debug window is open from the start
    FIRE_EVERY      = 0.11,             -- s: the flames behind the red button move so often
    TILE_ON         = { 1.0, 1.0, 1.0 }, TILE_OFF = { 0.30, 0.31, 0.35 },          -- the colours of a tile of the debug window: switched on, switched off
    SWITCH_LETTERS  = { 17, 86 },       -- the name of the weapon on SWITCH: how big its letters are (this size is also stored in the save), and how much room there is for it (a long name gets smaller letters)
    SWITCH_NAMES    = { [7] = "G.SWORD" },                -- a shorter name for that button (the whole one would be too small to read there)
    GEAR_NAMES      = { clone = "CLONE", bike = "BIKE" },                           -- his two secret weapons there
    LINE_LETTERS    = { 30, 364 }, CARD_LETTERS = { 34, 384 },                     -- the same for the three lines of the prescript on their card, and for the name of a secret one
    LINE_OPEN       = { 0.92, 0.96, 1.0 }, LINE_DONE = { 0.36, 0.92, 1.0 },        -- the letters of the prescript: still to do, done
    SECRET_OPEN     = { 1.0, 0.92, 0.90 }, SECRET_DONE = { 1.0, 0.40, 0.36 },      -- the same on the red card of a secret one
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
    CARRIER_SCAN_PER_TICK = 16, START_CALLS = 45,       -- (when he appears: so many pictures looked at, and so many game calls at most, in one tick)
    LATE_FROM       = "blow1", LATE_AFTER = 1.5,         -- (his motorcycle, the rings of light and his clone: he takes their pictures over so many seconds after he has appeared, so that his start stays light)
    LONGEST         = 0.20,             -- the game let him wait (seconds): so much of it is made up for at once
    FOLLOW          = { 0.07, 0.25 },   -- how softly the drawing follows the hidden block (sideways, up-down: 0..1 in 1/60 s)
    EXPOSE_STATE    = false,
}
