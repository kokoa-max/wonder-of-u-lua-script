#!/bin/bash
# his two still frames (run, hurt), all seven afterimages and his face, four at a time, then the effect pictures and their sizes, then the script is joined again
T=/home/user/yoru/textures; cd /tmp/claude-0/s/411227670288/scratchpad
./venv/bin/python -I /home/user/yoru/tools/draw_attacks.py $T | tail -1
./venv/bin/python -I /home/user/yoru/tools/draw_effects.py $T /home/user/horseman/textures /home/user/yoru/src/2_effects.lua > /dev/null
/home/user/yoru/tools/join.sh > /dev/null      # (the poses come from the script: it has to be the newest one)
for f in run hurt; do (CHIP=/home/user/yoru/yoru.lua timeout 100 ./venv/bin/python -I /home/user/yoru/tools/bake_frame.py $T $f 2>&1 | tail -1 | cut -c1-160) & done; wait      # (before c_run, which is made out of run_whole)
for g in "c_dash c_cutA c_cutB c_stand" "c_run c_sit fig"; do
  for p in $g; do (POSE=$p timeout 100 ./venv/bin/python -I /home/user/yoru/tools/bake_copies.py $T 2>&1 | tail -1) & done
  [ "$g" = "c_run c_sit fig" ] && (timeout 100 ./venv/bin/python -I /home/user/yoru/tools/bake_face.py $T 2>&1 | tail -1) &
  wait
done
./venv/bin/python -I /home/user/yoru/tools/draw_effects.py $T /home/user/horseman/textures /home/user/yoru/src/2_effects.lua | grep "c_\|fig\|face\|run"
/home/user/yoru/tools/join.sh
