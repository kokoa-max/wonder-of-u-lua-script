#!/bin/bash
# his two still frames (run, hurt), the afterimage of his run (or the ones that are named), then the sizes and the script again: bake_frames.sh ["c_run c_stand"]
T=/home/user/yoru/textures; cd /tmp/claude-0/s/411227670288/scratchpad; export CHIP=/home/user/yoru/yoru.lua
for f in run hurt; do (timeout 100 ./venv/bin/python -I /home/user/yoru/tools/bake_frame.py $T $f 2>&1 | tail -1 | cut -c1-330) & done; wait
for p in ${1:-c_run}; do (POSE=$p timeout 100 ./venv/bin/python -I /home/user/yoru/tools/bake_copies.py $T 2>&1 | tail -1) & done; wait
./venv/bin/python -I /home/user/yoru/tools/draw_effects.py $T /home/user/horseman/textures /home/user/yoru/src/2_effects.lua | grep "run\|hurt\|c_stand"
/home/user/yoru/tools/join.sh
