# wonder-of-u-lua-script

Lua chip scripts for the game **Melon Sandbox**, with the pictures and the tools that build them into saves.

## What is in here

| Folder | What it is |
| --- | --- |
| `yoru` | **Yoru**, a very quick samurai who leaves afterimages, with a second form and a golden aura |
| `gorgon` | **Gorgon Melon**, one of the game's own melons with living snakes: whoever looks at his eyes turns to stone, and a button puts a bandage over them |
| `killer` | Outis, a killer in a suit who draws one of nine weapons at random for every attack: lance, hatchet, stiletto, bastard sword, rapier, hammer, greatsword, whip and scythe (joystick, five skills, prescripts, a golden second form, a clone, a motorcycle, SWITCH, RUN, JUMP, AUTO, DEBUG) |
| `horseman` | **Headless Horsemen**, rider and horse with fire, chain and a skeleton army |
| `horse` | **Horse**, a horse that livings can ride |
| `verity`, `wendigo`, `symbiote`, `roach_emperor` | the creatures **Verity**, **Wendigo**, **Nightgraft** and **Ungeziefer Kaiser** |
| `dragon`, `chained`, `glimmer_wader`, `sable_regent` | **Storm Dragon**, **Chained Wraith**, **Glimmer Wader**, and pictures for a centaur knight |
| `stand_template`, `stands`, `gilded_hour` | the base for all stands, and the stands made with it (The Dirt / The Gold, Firing Ablaze, Grey Stand, 4, Dust Devil) |
| `outfit`, `cape_sleeves`, `blue_skirt`, `skirt_test` | clothes with physics: cape, sleeves, skirt |
| `laser_melon`, `toxic_melon`, `midas_v2`, `golden_touch` | melons with a power |
| `scp3008`, `scp096` | two SCP adaptations (see Credits) |
| `WonderOfU`, `wonder_of_u_mod`, `philip_ego` | the first scripts |
| `melon_tools` | templates and helpers that several projects share |

Inside a project:

- `src/` holds the script in numbered parts. Joined in that order they are the complete script. The settings are in the first part.
- `textures/` holds the pictures that go into the save.
- `tools/` holds the Python tools: they cut and draw pictures, join the script and build the `.melsave`.

## Working on it

1. Run `./link.sh` once after cloning. The tools look for the projects under `/home/user`.
2. The tools need Python 3 with `pillow`, `numpy` and `lupa`. The tests also need `melon_lua` and `Box2D`.
3. Example: `yoru/tools/join.sh` joins Yoru's script, and `yoru/tools/build_yoru_save.py` builds his save.

Built saves, complete joined scripts, films and old copies are not kept here, because the tools make them from the sources.

## Credits

- `scp3008` is based on "SCP-3008" by Mortos, SCP Wiki (https://scpwiki.com/scp-3008), CC BY-SA 3.0, and is shared under the same licence.
- `scp096` is based on SCP-096 from the SCP Foundation wiki, CC BY-SA 3.0, and is shared under the same licence.
