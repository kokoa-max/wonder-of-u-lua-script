WONDER OF U - Melon Sandbox package
===================================

FOLDER STRUCTURE
WonderOfU/
  README.txt                  this file
  saves/WonderOfU.melsave     save containing the "Wonder of U" Lua Chip (script built in)
  scripts/wonder_of_u.lua     the same script, for pasting into a chip by hand
  textures/body/              your 9 body-part textures -> creature mod (mod editor)
      01_head.png  02_upper_torso.png  03_middle_torso.png  04_lower_torso.png
      05_upper_leg.png  06_lower_leg.png  07_foot.png  08_upper_arm.png  09_forearm.png
  textures/mod_icon/mod_icon.png    spawn-menu icon of the creature mod (mod editor)
  textures/chip_icon/chip_icon.png  thumbnail of the save (baked into WonderOfU.melsave)
  textures/animation/         not supported (see README inside)
  tools/build_save.py         rebuilds the save (PC only, needs Python + Pillow)
  tools/chip_template_1132.json  chip template used by build_save.py

INSTALL
1. Creature mod (in game, mod editor):
   - new creature mod, name it exactly:  Wonder of U
   - put each textures/body/ file into the matching body-part slot
     (arm and leg files go into both the left and right slots)
   - set textures/mod_icon/mod_icon.png as the mod icon, save the mod
2. Chip:
   - import saves/WonderOfU.melsave into your saves
     (or place a Lua Chip and paste scripts/wonder_of_u.lua)
3. Spawn the save. With nothing wired into "stand", the chip spawns its own
   living melon and that melon IS Wonder of U (BODY_SOURCE = "melon").
   To use your textured creature mod instead, set BODY_SOURCE = "mod" at the
   top of the script.
   Spawn the save again for another, independent Wonder of U.
   Deleting a chip also deletes its Wonder of U (DESPAWN_WITH_CHIP).

CHANGING IMAGES
- Creature textures / creature icon: edit the mod in the mod editor.
- Chip/save thumbnail: replace textures/chip_icon/chip_icon.png, then on a PC:
  python3 tools/build_save.py tools/chip_template_1132.json scripts/wonder_of_u.lua saves/WonderOfU.melsave textures/chip_icon/chip_icon.png

If the console says the mod was not found, it prints the names of installed
mods: copy the right one into CONFIG.MOD_NAME at the top of the script.
