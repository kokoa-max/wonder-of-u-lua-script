#!/bin/bash
# everything again, from the pictures to the save: rebuild.sh [save file]. Uses whatever lies in your_changes/ (see sheets.py)
Y=/home/user/yoru; cd /tmp/claude-0/s/411227670288/scratchpad; P="./venv/bin/python -I"
$P $Y/tools/cut_final.py $Y/your_pictures/final $Y/textures $Y/src/2_shapes.lua | grep -E "your picture|NOT USED"
$P $Y/tools/draw_second.py $Y/textures | tail -1          # (the second phase: the trail of his eye, blood; it needs the parts that were just cut)
$P -W ignore $Y/tools/draw_fire.py $Y/textures            # (the golden fire)
$P $Y/tools/draw_glint.py $Y/textures                     # (the glint of light: after draw_attacks.py, it takes the place of the old star)
$P $Y/tools/draw_whirl.py $Y/textures                     # (the blue whirl round his feet)
$P $Y/tools/draw_erase.py $Y/textures                     # (the brush stroke of the white cut, and the ink)
$P $Y/tools/draw_ink.py $Y/textures                       # (the cuts of SLASH: light and torn ink)
$P $Y/tools/draw_balls.py $Y/textures                     # (the balls of slashes: AIR CUTS, his last attack)
$P $Y/tools/draw_blood.py $Y/textures | cut -c1-100      # (the blood that flies out of a cut: four moments)
$Y/tools/bake_all.sh | tail -11
$P $Y/tools/sheets.py put effects
$P $Y/tools/draw_buttons.py $Y/textures $Y/your_pictures/final/21_all_together.png
$P $Y/tools/sheets.py put buttons
$Y/tools/join.sh | tail -2
./venv/bin/python $Y/tools/build_yoru_save.py $Y/yoru.lua $Y/textures "${1:-/home/user/Yoru.melsave}"
