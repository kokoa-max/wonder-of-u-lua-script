#!/bin/bash
# only the fire pictures again, then his new look on two grounds: redraw.sh <out.png> <fire pictures...>
cd /tmp/claude-0/s/411227670288/scratchpad; O=$1; shift
timeout 80 ./venv/bin/python -I /home/user/yoru/tools/draw_fire.py /home/user/yoru/textures "$@" | cut -c1-200
CHIP=${CHIP:-/home/user/yoru/yoru.lua} timeout 80 ./venv/bin/python -I yoru/p8/two_grounds.py $O
