# Outis, the killer

"Outis" is Greek for "nobody". He knows every weapon. His suit hides his traces, his white gloves hide his scent.

A calm killer who carries only one thing: a small golden handle with a chain. It sits in his breast pocket; he takes it out to attack and puts it back when he is done.
Before every attack one of his nine weapons is drawn by chance. Black liquid shoots out of the handle and hardens into that weapon, he strikes, and the liquid flows back into the handle.
He has his own look and his own weapons. Only the way of fighting comes from the study.

## How he behaves

- Calm. Stands with one hand in his trouser pocket and the other one on his chest. In a fight he waits a moment, completely still, about one body length in front of the target.
- Comes in with one low, leaning run (about half a second), partly faded out.
- After a combo he holds the last pose for a moment, then stands up straight again and puts the handle away.
- The handle always lies in his palm, fingers and thumb closed over it, whichever hand has it. When he only wants to look at it (a new prescript, the change of phase), the hand from his chest takes it out and the other one stays in his trouser pocket.
- Changes sides nearly every hit: in front, gone, behind the target, straight through again.

## How one attack runs

1. A weapon is drawn, and he counts in French: "Un", "Deux", up to "Neuf", white letters on a black strip at the top of the screen.
   Before the first weapon he pulls the handle out of his pocket (0.13 s) and tosses it from his raised hand into the other one; it turns over once (0.19 s).
2. He hops back or appears on the other side. The black liquid shoots out of the opening of his handle as a thin jet, swells and hardens into the weapon, while ink whirls round his waist.
3. He stands dead still for a moment, then snaps through the target: the camera punches in and everything stands still for a moment, only the light goes on. The map stays bright; it gets dark only in the red skill.
4. The whole cut is there at once, bright white with a blue-violet rim, and a white star with one long thin needle line sits on the target. After 0.2 to 0.3 s it cools down to two thin lines, then it is torn black ink and breaks into flakes.
5. Small glowing blue and white flakes, short orange streaks, blood on the ground. A strong hit gets a big orange burst.
6. The weapon loses its shape and runs back into the handle. The next one forms. The last blow of a row is the hardest: a bigger burst, a longer standstill, a harder push of the camera, a deep bang, and they fly further.

## The nine weapons

Every weapon has two moves, the scythe three. They take turns (the first one by chance), so the same one never comes twice in a row (`MOVES` in the settings).

| No. | Weapon | First move | Second move |
| --- | --- | --- | --- |
| 1 | Lance | straight thrust with long beams and two upright shock rings, throws the target far back | leaps up and dives down on the target behind the point |
| 2 | Hatchet | upward swing from low behind to over his head, he ends with his back turned | vanishes in a flat spinning ink disc, stands behind the target and cuts backhanded, looking over his shoulder |
| 3 | Stiletto | low before him, one very quick stab with his other fist on his belt, thin lines of light far past the target | a barrage: eleven quick stabs that hold the target where it is, then one deep thrust |
| 4 | Bastard sword | both hands, raised behind his head, then a deep step and one big round cut down to the ground | violet lightning round his legs, dashes low through the target and cuts from below up over his head |
| 5 | Rapier | one hand before his eyes, draws it back like a bow, then a dash straight through the target; holds the stretched pose | through the target, round, back through it, and a salute |
| 6 | Hammer | leaps and slams it down; everybody close by is thrown up | from high behind him down along the ground and up: whoever stands there flies |
| 7 | Greatsword, longer than he is tall | rests on his shoulder with the other hand in his pocket, then one huge overhead swing | a somersault with the sword, both hands smash it down |
| 8 | Whip | snaps out straight, catches the target and pulls it to him | three lashes onto the same target, from above, from the side and once more from above: that one throws it on the ground |
| 9 | Scythe | appears behind the target with the scythe over his head, cuts once all the way round himself, ends low with the scythe behind him | the blade goes high over his head and down behind the target, hooks it and lays it at his feet. Third move: low before him, he shoots through the target and takes it along with the blade, which ends high behind him |

The first moves are single blows (`src/9a_moves.lua`), the second ones are rows of beats (`src/9a_rows.lua`: for every beat the pose, the time, the way his legs go, the light and what it does to the target).
While a weapon moves it stretches along its way and gets thinner or wider across, and springs back at the end (`K.stretch` and `PULL` in `src/5_body.lua` and `src/9a_moves.lua`, `STRETCH` in the settings). When he stands still it is exactly the drawing again.

## His five skills

| Button | What he does |
| --- | --- |
| Green | 2 random weapons in a row |
| Dark blue | 3 random weapons in a row |
| Light blue | 4 random weapons in a row |
| Yellow | 3 attacks with one single weapon, which stays in his hand all the time. SWITCH changes which one |
| Red | all 9 weapons: the eight others once each in a random order, then the scythe as the big last hit (see "The end of the red skill"). Locked and gray until all nine weapons have been used AND his prescript is done |

The red skill has to be earned twice. Every weapon he uses counts, and weapons that have not been used yet are drawn first, so green, dark blue and light blue once each (2 + 3 + 4) are just enough. And his prescript has to be done. Then the button
gets its colours, golden fire burns behind it, and the black aura bursts out of his back. Using the red skill locks it again and ends his power boost (`RED_LOCKED` in the settings, false = always free).

## His prescripts (`src/9a_mission.lua`; inside the script they are still called missions)

- He gets one from his golden handle: he takes it out and looks at it, and a small screen floats over it. The card at the top left shows the three things he has to do and how far he is.
- Every prescript is three different things that he can do, drawn by chance, the first one too, and nothing comes that was in the one before:

| One of moving (`MISSION_MOVE`) | One of his skills and weapons (`MISSION_SKILL`) | One of fighting (`MISSION_FIGHT`) |
|---|---|---|
| RUN so many metres | S1 green, S2 dark blue, S3 light blue, YELLOW: use the skill so many times | KILL so many |
| WALK so many metres | (weapon) HIT: land hits with that weapon (yellow skill and SWITCH) | HIT: land so many hits |
| JUMP | WEAPONS: strike with so many different ones | COMBO: hits in a row; when something hits him it starts again |
| SWITCH: he shows another weapon | | (weapon) KILL: a kill with that weapon |
| STAND STILL so many seconds, in one go | | KILL MARKED: the one with his flower |
| | | HIT 2 AT ONCE: two with one blow (whoever already lies there counts too) |
| | | KILL UNHURT: when something hits him it starts again |

- How much of each: `MISSION_MANY`. With weapons switched off in the debug window none asks for one of them. In AUTO he also does what he would not do by himself (jump, switch, stand still, take the weapon that is asked for, go for the marked one first, strike so that one flies into another).
- If a game should not let the script write on the card, it is always the one that is stored on it (`MISSION_PLAIN`), so the card is never wrong.
- When all three are done the handle beeps three times and its screen says CLEAR_. From then on he has his power boost: he is quicker, waits less between his attacks, every blow brings two more crossing cuts and more damage (`BOOST_...`). It lasts until he has used the red skill.
- The PRESCRIPT button gives him a new one at any time. After a used red skill the next one comes by itself.

In AUTO he works on them by himself. Some cannot be done everywhere (hit two at once, with only one living there): when nothing on the card has moved for 45 seconds (`MISSION_PATIENCE`) he takes the handle out and asks for another one.

### The two secret ones

After two cleared prescripts (`SECRET_AFTER`) a secret one comes: a red card with its name on it and another beep. Clearing it counts like any other one, and it unlocks a secret weapon. SWITCH reaches it after the scythe. What he has to do for it is in `SECRET` in the settings.

| Name | What he has to do | What he gets |
| --- | --- | --- |
| SAIKAI | HIT 2 AT ONCE three times, SAME SKILL AGAIN twice (the same skill twice in a row), KILL 2 | his clone |
| NURTURING WAY | NEVER STOP for 200 metres (letting go of the joystick = from the beginning), RUN OVER 3, a kill with the whip | his motorcycle |

He keeps both for as long as he is on the map.

## His clone (`src/9a_clone.lua`, `tools/clone.py`)

- It is made of the black liquid and copies all of his moves, flipped: it stands on the other side of a mirror and does what he does, at the same moment.
- He stands: back to back with him. He walks off: it goes the other way and melts when it is too far away, and comes up again behind his back when he stops. In a fight it takes the other side of his target, for every blow anew, with cuts of ink. Its blows do half of his damage on top of his (`TWIN_DAMAGE`).
- Its body is drawn anew out of the shapes of his (black, wet, two eyes that shine), in ten pieces; its legs end in drops, and it stands in a puddle of ink. Its weapons are plain liquid shapes: a blade, an axe, a whip, a scythe. It is a picture: nobody can hit it, and it does not touch anything.
- The big last hit of the red skill belongs to him alone.

## His motorcycle (`src/9a_bike.lua`, `tools/bike.py`)

- My own drawing of a heavy black motorcycle, from the side. He holds his golden handle against it and black liquid pours out and forms it under him; the handle stays plugged into its side, because the liquid is what it runs on. It leaks everywhere.
- He sits on it like any rider, both hands on the bars. The joystick drives (`BIKE_SPEED`), its wheels turn, the wind tears ink off it when it is fast, it leans back when it starts and dips when it brakes. Whoever is in the way is run over.
- Only the whip fits here: he lashes by himself at everybody he passes, with six moves that take turns (over his head, behind him, low, across, one that drags its victim along, one behind the rear wheel).
- All five skill buttons are gray and dead until SWITCH gets him off again. In AUTO he drives to and fro through everybody.

## The debug window

DEBUG opens it. Nine tiles, one for each weapon: bright = it can come, dark = it cannot. With only the scythe left, every skill uses only the scythe. The last bright one cannot be switched off. Two broad tiles: his clone and his motorcycle, bright = he has it (no prescript needed).
PRESCRIPT: NOT DONE / DONE (for whoever does not feel like doing it). MODE: PHASE 1 / PHASE 2 changes his form.
"All weapons used" always means all that are switched on. Without the scythe the greatsword does the last cut (else the bastard sword, else any but the whip).

## He counts

The word at the top of the screen says how many of the nine weapons he has used: Un, Deux, Trois, Quatre, Cinq, Six, Sept, Huit, Neuf. At Neuf all of them have been used. In the red skill he counts from Un to Neuf again: the eight quick
attacks are Un to Huit, and Neuf comes in the silence before the last cut. The strip is a stroke of his ink with my own pixel letters (`tools/words.py`). It lies on the panel, always at the same place, so it can be read whatever the camera does, and it costs no picture holder (`COUNTS`, false = he does not count).

One press is the whole row (`SKILLS` in the settings). A skill that is pressed meanwhile comes right after it. In a row no weapon comes twice.

While a row carries him out of the middle of the screen the camera goes along with him, but only if the player was watching him, and as soon as the player moves the camera it is the player's again (`CAMERA_ALONG`, 0 turns it off).

## How he holds them

What the study of a professional with one handle and many weapons taught me, and what Outis does with it in his own poses (`tools/poses.py`, one picture of all: `tools/sheet_poses.py`):

1. One hand on the weapon, nearly always. The other hand always says something: open and stretched far out behind him, a fist held up beside his head or stretched out in front, or in his pocket.
2. He turns with the blow. While he raises a weapon you see half of his back (the axe, the hammer, the bastard sword) or all of it (the scythe), and when it lands you see his chest: his shirt and tie, one shoulder in front, the other one behind.
3. Legs like a wide A, both straight, 25 to 40 degrees out. For the deep steps (lance, rapier, bastard sword, whip) the front thigh is nearly level and the rear leg is one straight line behind him. The same foot stays in front through a whole move, and the weapon stays in the same hand.
4. His chin is up and his eyes are on the target, even over his shoulder.
5. Arm and weapon make one long line.
6. He snaps. From the ready pose to the end of the strike it takes one to three pictures; the light of the cut shows the way of the blade. Then he stands dead still in the last pose. That stillness is what makes him look sure of himself.
7. He glides the last metres in his pose, without running legs. A pale copy of him stays where he started.
8. While a weapon forms, a flat whirl of black ink turns round his waist and then flies apart.

## Standing, running, hurt

- Standing: one hand in his trouser pocket, the other one flat on his chest, the handle in his breast pocket. It is the pose he has whenever he does nothing: from the run, the walk or a hit, and when he has put the handle away, he goes straight into it in about a third of a second
  (`IDLE_TIME`, `RUN_DOWN`), the hand from his face to his chest, the other one stays at his pocket; and straight out of it when he sets off. His arms only hang down while the handle is in his hand.
- Running: always the pose of the user's picture, bent low, his open hand before his face. It never sits still: with every push he stretches out to the front and gathers again, only left and right, never up and down (`RUN_TWEEN`, `RUN_BEAT`,
  `RUN_SWAY`), and his body stays behind a little when he shoots off and leans on once when he stops (`RUN_WEIGHT`). Pale streaks of wind, pale ghosts and dust stay behind him.
- Walking: the same, slower and softer.
- Jumping: only his body goes up. There is no animation for it; he keeps the pose and the movement he had before.
- Hurt: he leans back, one knee up, his open hand over his face, and black ink runs out of his breast pocket and winds round him.
- When he looks left you see the burnt side of his face: that is a second head (`head_m`), because the game can only mirror a picture.

## Whom he goes for

- Any living. For every weapon he takes the one that is nearest to him then. One of them carries his mark: at about the same distance that one comes first (`MARK_PULL`). Every ten seconds the mark goes on to another one by itself (`MARK_EVERY`).
- A hit only makes him flinch; he does not strike back by himself. He follows a target that is still flying.
- In the red skill of his golden form he jumps into the middle of a group and hits everybody else first. The marked one is kept for the last cut.

## His two auras (`tools/aura.py`, `src/8b_auras.lua`)

- Black: only while the red skill is ready. Long silky ribbons of ink fan out from the middle of his back with fine pale-golden rays between them, soft black smoke creeps over the ground, small needles fly off. It stays behind when he dashes.
- Golden: in his golden form, always. A web of soft light without outlines, nearly white close to him, yellow, then amber, that flows upwards; a ring of pale violet light round his feet. One of the game's own lamps glows with it.
  The map stays as bright as it is. Only in his red skill the world round him is nearly black, and at the moment of a hit he is a dark shape in front of the light; the dark ends with the white flash of the last cut (`FLAMES`, `BLACK`, `GOLDEN_NIGHT`, `GLOW_LIGHT`).
  In his first form he has no light of his own: there the map is only dimmed during the red skill, and in the silence before the last cut the dark closes in on him from all sides until he is a black shape in what is left of the daylight.
- In the red skill of the golden form three golden rings of light turn round every weapon, close together with a small gap (`tools/ring.py`, `RING_...`). They run out of the handle with the weapon and flare up with every blow.

## Golden form

- There is no button for it. When his 5000 health are gone he does not fall (or choose PHASE 2 in the debug window). He turns the burnt side of his face to you, takes the golden handle out and looks at it like at a pocket watch. A curtain of smoke (`tools/veil.py`) closes over his face, and when it lifts
  the burn is worse and his hair is grey (the user's own two heads, as drawn). Then golden fire bursts out of him: 5000 health again, quicker and stronger, his buttons change to their second pictures, and it stays.
- All his attacks turn blue: cuts, stabs, needle lines, stars on the target and the flakes. The weapons themselves stay as they are.
- In the red skill the eight quick hits come even faster, each time at the one he has left alone for the longest time.
- When these 5000 are gone too he falls for good. Any button brings him back as he was at the start.

## The end of the red skill (both forms; `RED_FINALE`, false = nine plain attacks in his first form)

- After eight weapons the scythe takes its shape and goes round and round (`GOLDEN_FLURRY`), then one huge cut upwards.
- He holds it high in complete silence, black, one giant cut from very near while the camera pulls back, everything stands still, a white flash.
- Then he stands with his back to the camera, one hand in his pocket, the other one low on the scythe with a straight arm, the blade on the ground (`tools/back_view.py`: broad shoulders, a slim back, a small waist). Hardly any blood in it.
- In his first form the cuts are white instead of blue, and there are no rings of light and no golden fire. From the silence on nothing can hurt him; before that he can still be shot down into his golden form.
- He borrows your camera for it. If you have moved it yourself, or were looking at something else, it goes back to exactly that place.

## Colours of his attacks

| | Normal | Golden form |
| --- | --- | --- |
| Core | white | light blue (153, 218, 254) with only a hint of white |
| Body | pale blue (211, 238, 255) to (161, 187, 230) | strong blue (107, 154, 250) to (82, 117, 230) |
| Rim | blue-violet (100, 127, 190) | deep blue (63, 93, 195) |
| Tail that turns to ink | (47, 57, 82) to black | dark blue (42, 56, 113) to (34, 42, 80), then black |

## Rules for the draw

- Never the same weapon twice in one row.
- Weapons he has not used yet come first, until all nine have been used and the red skill is ready.
- The red skill takes a fresh pack. The scythe is not part of its draw: it is kept for the end. (Switched off in the debug window: the greatsword does the last hit, without that the bastard sword.)

## The save

- `src/` is the script in parts, `tools/join.sh` joins and compiles it (`outis.lua`, not in the repository), `tools/build_outis_save.py <script> <textures> <save>` builds the save.
- 5000 health in both forms. All of it can be set at the top of `src/1_config.lua`.
- The screen (`tools/layout.py`, after the user's own sketch): joystick; the five skills round the yellow one; RUN, SWITCH, PRESCRIPT and beside it JUMP; AUTO (he hunts by himself and uses his skills one after the other; touch the joystick and he is yours again); DEBUG with its window; the card of his prescript, white or red.
- It is made of five of the game's UI controllers with 12, 16, 15, 10 and 10 things. 1 = the joystick and all skills, 2 = the small round buttons and the counted words, 3 = the debug window, 4 = the two cards, 5 = the flames and the gray skills.
  Every object in the save needs a number of its own ("instanceId"): in version 6 all panels had the same one, and the game left the second and third empty without a word. The builder now refuses to write such a save, and the script switches every panel on by itself (`PAD_ON`). What is on the screen is told by wires from the chip ("Element shown"); texts and colours are written by the script.
- The game's own letters are broad (0.84 of their size, only I, 1 and the stroke are narrow). `K.fit` makes them so small that a text stays on the card and a weapon's name inside the round button (`LINE_LETTERS`, `SWITCH_LETTERS`; the greatsword has a short name there, `SWITCH_NAMES`).
- The skill buttons carry the user's own pictures, one set for each form. They are not in this repository; `tools/skill_buttons.py <folder with the icons> <textures folder>` prepares them for the save.
- 125 picture holders at 61 ticks a second. More than 127 are not allowed (the builder refuses them): with 184 of them version 9 got the sign MEMORY OVERLOAD in the real game, versions 6 and 7 with 127 did not, and a test chip that did nothing at all got it with 183. So the holders themselves cost memory all the time, used or not.
  How it got from 184 to 125: the counted words are on the panel; a flame, a cut or a ring that is needed twice is one picture, turned over or mirrored; the clone and the motorcycle have fewer and bigger pieces and borrow his cuts, his pool and his smoke. Those of the clone, the motorcycle and the rings are taken over a moment after he has appeared (`LATE_FROM`), so that his start stays light.
- The script in the save is a shorter version of `outis.lua` (`tools/slim.py`): all settings with their comments, the headings of the sections, but no empty lines and no comments in between. The tool proves that both are the same program, word by word.
- Version 4 was slowed down in the real game: the sign LUA CHIP OVERLOADED was on from the moment he was placed, and then the game lets a chip run only for about 0.2 seconds of every second. Nobody outside the game knows the exact limit, so version 5 makes everything small that
  happens at the start: the main part runs 17,000 instructions instead of 89,000 (one table with all picture holders instead of counting the same list again and again), the pictures are taken over in small portions, there are 42 fewer of them, and the panels are read one after the other.
- Seen in the real game: version 6 runs at full speed without the overload sign; joystick, skills, counting and effects are there, its second and third panel were missing. Version 7: all buttons, the mission card with its words and the name on SWITCH are there, still without the overload sign. Version 9: everything is there (the red card and the clone were not in the video), the debug window and all five panels work, the script can show and hide things on the panel by itself, but the sign MEMORY OVERLOAD was on. (Version 10 has not been seen in the real game yet.)

## What is drawn so far

- His body is the user's own drawing: black hair, golden eye, a bloody wound on his forehead, black suit, white shirt, white gloves, a gold V-shaped badge over two stripes on the sleeve. `tools/cut_parts.py` cuts it into jointed parts. Only what nobody sees while he stands is added: fillers inside the joints, and four small pieces of his own cloth that turn every bent knee and elbow into a sharp corner (`corner()` in `tools/rig.py`).
- His weapon is the user's own drawing too: the golden handle with the chain, half as large as drawn so that it fits into his fist.
- `tools/rig.py` puts him together and poses him (his shoulders are free: they slide up to 6 pixels forward, 4 back and 5 up with the arm, `FREE`), `tools/preview.py` makes the preview picture.
- All nine weapons are the user's own drawings. `tools/cut_weapons.py` cuts them out of one sheet, all at the same scale, and puts them on the handle with one pixel of space on both sides. The whip is one drawn link that is repeated: a rod at the handle, five links and the tip, once hanging and once stretched out. Their pictures are finer than he is (about two of their pixels for one of his).
- For his attacks he has three more views (`tools/views.py`): half turned to you, half turned away and from behind, each one picture of his jacket in the user's way of drawing cloth, with two square shoulders as pieces of their own, and the back of his head as the user drew it (`tools/cut_model.py`).
- `tools/draw_fx.py` draws his cuts, stars, ink and the blue flower that marks his target, `tools/draw_buttons.py` the small buttons and the picture of the save, `tools/screen.py` the cards of his prescripts, the tiles of the debug window and the golden fire, `tools/bake_script.py` puts sizes and poses into the script.
- `tools/hold.py` puts handle and weapon into his hand (his arms bend by themselves), `tools/poses.py` holds all his poses, `tools/sheet_poses.py` draws them. `tools/weapons.py` hands out the finished weapon pictures, `tools/wind.py` draws the pale streaks behind him when he runs.
