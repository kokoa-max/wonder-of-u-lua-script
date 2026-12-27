# Outis, the killer (plan and first drawings, no script yet)

"Outis" is Greek for "nobody". He knows every weapon. His suit hides his traces, his white gloves hide his scent.

A calm killer with empty hands. Before every attack a number from 1 to 9 is drawn. Ink runs together into that weapon, he strikes, and the weapon melts away again.
He has his own look and gets his own weapon pictures. Only the way of fighting comes from the study.

## How he behaves

- Calm. Stands still with his hands together or one hand in his pocket, waits half a second to a second in front of the target, about one body length away.
- Comes in with one low, leaning run (about half a second), partly faded out.
- After a combo he holds the last pose for half a second to a second, then stands up straight again.
- Changes sides nearly every hit: in front, gone, behind the target, straight through again.

## How one attack runs

1. The number rolls like a slot machine and stops on 1 to 9.
2. Ragged black ink loops round his waist (0.2 to 0.35 s) become the weapon.
3. Wind-up, then the hit: zoom in, everything stands still for 0.3 to 0.6 s.
4. The cut is bright white with a blue-violet rim, a white star with one long thin needle line sits on the target. After 0.2 to 0.3 s the cut turns into black ink ribbons and breaks into flakes.
5. Small glowing blue and white flakes, short orange streaks, blood on the ground. A strong hit gets a big orange burst.
6. The weapon melts, the next one forms.

## The nine weapons

| No. | Weapon | Move | From the start to the hit |
| --- | --- | --- | --- |
| 1 | Hand axe | upward swing from low behind to over his head, he ends with his back turned | 0.65 s |
| 2 | Short broad blade | vanishes in a flat spinning ink disc, stands behind the target and cuts backhanded, arms spread | 0.3 s |
| 3 | Lance | straight thrust with long beams and two upright shock rings, throws the target far back | 0.25 s |
| 4 | Thin thrusting sword | very quick straight stab, thin lines of light far past the target, other hand at the belt | 0.5 s |
| 5 | Rapier with a thorny guard | drawn back at the hip, then a dash straight through the target, holds the stretched pose in the dark | 0.6 s |
| 6 | Greatsword, longer than he is tall | rests on his shoulder with the other hand in his pocket, then one huge overhead swing | 1.15 s |
| 7 | Scythe with a shaft like a thorny branch | appears behind the target, wide flat cut all around himself | 0.5 s |
| 8 | Straight sword | violet lightning round his legs, dashes through with a low sweeping cut, blade stretched out behind him | 0.3 s |
| 9 | Longsword in both hands | raised behind his head, turns and drops on one knee with a big round cut | 0.5 s |

Combos get longer: two weapons, then three, then four.

## Whom he goes for

- One target carries his mark. Alone or in a small group he goes straight for that one and stays on it for the whole combo.
- Whoever hits him becomes the target at once: he staggers, stands up calmly and answers with three strong hits (greatsword, lance, longsword).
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

## Rules for the draw (suggestion)

- Never the same weapon twice in a row.
- The scythe finisher is not part of the draw.

## Still open

- Which head he gets: the hat (his eyes always in the shadow), the mask (the number of the weapon lights up on it like the eyes of a die) or the cloth (dark red hair tied back, black cloth over mouth and nose).
- The nine weapon pictures: his own designs, handle on the left, tip on the right, in the pixel size of his body.

## What is drawn so far

- `tools/heads.py` draws the three heads, `tools/cut_parts.py` cuts the jointed parts (suit, shirt, gloves and shoes are the user's own drawing; the rank stripes, the tie and the round joints are added).
- `tools/rig.py` puts him together and poses him, `tools/preview_heads.py` makes the picture with all three heads.
