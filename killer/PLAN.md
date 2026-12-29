# Outis, the killer

"Outis" is Greek for "nobody". He knows every weapon. His suit hides his traces, his white gloves hide his scent.

A calm killer who carries only one thing: a small golden handle with a chain. It sits in his breast pocket; he takes it out to attack and puts it back when he is done.
Before every attack a number from 1 to 9 is drawn. Black liquid shoots out of the handle and hardens into that weapon, he strikes, and the liquid flows back into the handle.
He has his own look and his own weapons. Only the way of fighting comes from the study.

## How he behaves

- Calm. Stands with one hand in his trouser pocket and the other one on his chest. In a fight he waits a moment, completely still, about one body length in front of the target.
- Comes in with one low, leaning run (about half a second), partly faded out.
- After a combo he holds the last pose for half a second to a second, then stands up straight again.
- Changes sides nearly every hit: in front, gone, behind the target, straight through again.

## How one attack runs

1. The number rolls like a slot machine and stops on 1 to 9.
   With the first weapon he pulls the handle out of his pocket meanwhile (0.28 s).
2. He hops back or appears on the other side. The black liquid comes out of the opening of his handle, whirls round his waist and hardens into the weapon.
3. He stands dead still for a moment, then snaps through the target: the scene is dark, the camera punches in and everything stands still for a moment, only the light goes on.
4. The whole cut is there at once, bright white with a blue-violet rim, and a white star with one long thin needle line sits on the target. After 0.2 to 0.3 s it cools down to two thin lines, then it is torn black ink and breaks into flakes.
5. Small glowing blue and white flakes, short orange streaks, blood on the ground. A strong hit gets a big orange burst.
6. The weapon loses its shape, runs back into the handle and drips. The next one forms.

## The nine weapons

| No. | Weapon | Move |
| --- | --- | --- |
| 1 | Lance | straight thrust with long beams and two upright shock rings, throws the target far back |
| 2 | Hatchet | upward swing from low behind to over his head, he ends with his back turned. Second move: vanishes in a flat spinning ink disc, stands behind the target and cuts backhanded, looking over his shoulder |
| 3 | Stiletto | low before him, one very quick stab with his other fist on his belt, thin lines of light far past the target |
| 4 | Bastard sword | both hands, raised behind his head, then a deep step and one big round cut down to the ground. Second move: violet lightning round his legs, dashes low through the target and cuts from below up over his head |
| 5 | Rapier | one hand before his eyes, draws it back like a bow, then a dash straight through the target; holds the stretched pose |
| 6 | Hammer | leaps and slams it down; everybody close by is thrown up |
| 7 | Greatsword, longer than he is tall | rests on his shoulder with the other hand in his pocket, then one huge overhead swing |
| 8 | Whip | snaps out straight, catches the target and pulls it to him |
| 9 | Scythe | appears behind the target with the scythe over his head, cuts once all the way round himself, ends low with the scythe behind him |

While a weapon moves it stretches along its way and gets thinner or wider across, and springs back at the end (`K.stretch` and `PULL` in `src/5_body.lua` and `src/9a_moves.lua`, `STRETCH` in the settings). When he stands still it is exactly the drawing again.

Combos get longer: two weapons, then three, then four.

## How he holds them

What the study of a professional with one handle and many weapons taught me, and what Outis does with it in his own poses (`tools/poses.py`, one picture of all: `tools/sheet_poses.py`):

1. One hand on the weapon. The other hand always says something: in the pocket, before his eyes, a fist stretched out in front, flat at the belt, or stretched far out behind him as a counterweight. Both hands only for the bastard sword, the hammer, the scythe before its big cut, and the finisher.
2. Legs like a wide A, both straight, 25 to 40 degrees out. For the deep steps (rapier, bastard sword, hammer) the front thigh is nearly level and the rear leg is one straight line behind him.
3. His body stays upright, his chin up, his eyes on the target, even over his shoulder. He bends forward only at the end of the scythe, the hammer and the bastard sword.
4. Arms and weapon make one long line.
5. He snaps. From the ready pose to the end of the strike it takes one to three pictures; the light of the cut shows the way of the blade. Then he stands dead still in the last pose for 0.4 to 1 second. That stillness is what makes him look sure of himself.
6. He glides the last metres in his pose, without running legs. A pale copy of him stays where he started.
7. While a weapon forms, a flat whirl of black ink turns round his waist for about 0.2 seconds and then flies apart.

## Standing, running, hurt

- Standing: one hand in his trouser pocket, the other one flat on his chest, the handle in his breast pocket.
- Running: one still picture, bent low, his open hand before his face. It stretches forwards and backwards with every push and leaves a pale ghost behind.
- Hurt: he leans back, one knee up, his open hand over his face, and black ink runs out of his breast pocket and winds round him.
- When he looks left you see the burnt side of his face: that is a second head (`head_m`), because the game can only mirror a picture.

## Whom he goes for

- One target carries his mark. Alone or in a small group he goes straight for that one and stays on it for the whole combo.
- Whoever hits him becomes the target at once: he staggers, stands up calmly and answers with three strong hits (greatsword, lance, bastard sword). He also follows a target that is still flying.
- In the golden mode he jumps into the middle of a group and hits everybody else first. The marked one is kept for the finisher.

## Golden mode and finisher

- Golden flames, black feather-like ink bursts out of him, everything around goes dark.
- All his attacks turn blue: cuts, stabs, needle lines, stars on the target and the flakes. The weapons themselves stay as they are.
- Nine steps, about 0.8 to 1 s each, no pauses: eight quick hits with changing weapons, nearly every one at somebody else. The ninth is always the scythe: several round cuts with a spinning ring over his head.
- Finisher: scythe held high with a flash, black screen, one giant diagonal cut that stands still for about 0.6 s, dark red screen, blood. He stands calmly beside it.

## Colours of his attacks

| | Normal | Golden mode |
| --- | --- | --- |
| Core | white | light blue (153, 218, 254) with only a hint of white |
| Body | pale blue (211, 238, 255) to (161, 187, 230) | strong blue (107, 154, 250) to (82, 117, 230) |
| Rim | blue-violet (100, 127, 190) | deep blue (63, 93, 195) |
| Tail that turns to ink | (47, 57, 82) to black | dark blue (42, 56, 113) to (34, 42, 80), then black |

## Rules for the draw

- Never the same weapon twice in a row.
- The numbers are drawn like cards from a pack: all of them come up before one comes again.
- The finisher with the scythe is not part of the draw.

## The save

- `src/` is the script in parts, `tools/join.sh` joins and compiles it (`outis.lua`, not in the repository), `tools/build_outis_save.py <script> <textures> <save>` builds the save.
- A joystick to walk and six buttons: ATTACK (again and again: the next weapon, up to four in a row), GOLDEN, MARK (the next living), RUN, JUMP, AUTO (he hunts by himself; touch the joystick and he is yours again).
- 1000 health; at 0 he falls on his back and lies in a pool of ink, any button brings him back. All of it can be set at the top of `src/1_config.lua`.
- 127 picture holders at 61 ticks a second. In the game's Lua engine he needs less than half of the time Yoru needs.
- Tested in a simulated world only, not yet in the real game.

## What is drawn so far

- His body is the user's own drawing: black hair, golden eye, a bloody wound on his forehead, black suit, white shirt, white gloves, a gold V-shaped badge over two stripes on the sleeve. `tools/cut_parts.py` cuts it into jointed parts. Only what nobody sees while he stands is added: fillers inside the joints, and four small pieces of his own cloth that turn every bent knee and elbow into a sharp corner (`corner()` in `tools/rig.py`).
- His weapon is the user's own drawing too: the golden handle with the chain, half as large as drawn so that it fits into his fist.
- `tools/rig.py` puts him together and poses him (his shoulders are free: they slide up to 6 pixels forward, 4 back and 5 up with the arm, `FREE`), `tools/preview.py` makes the preview picture.
- Seven of the nine weapons are the user's own drawings (`tools/cut_weapons.py` cuts them and puts them on the handle with one pixel of space on both sides); the hammer and the whip are drawn by `tools/weapons.py`. `tools/liquid.py` lets hundreds of small balls of liquid run out of the handle until they have become the weapon, `tools/shine.py` makes them wet, black and shining.
- `tools/draw_fx.py` draws his cuts, stars, ink, flames, the blue flower that marks his target and the numbers, `tools/draw_buttons.py` the six buttons and the picture of the save, `tools/bake_script.py` puts sizes and poses into the script.
- `tools/hold.py` puts handle and weapon into his hand (his arms bend by themselves), `tools/poses.py` holds all his poses, `tools/sheet_poses.py` draws them, `tools/sheet_weapons.py` draws all nine weapons, `tools/clip_weapons.py` films them.
