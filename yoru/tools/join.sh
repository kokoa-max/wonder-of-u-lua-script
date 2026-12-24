#!/bin/bash
# joins the parts of the script to yoru.lua and checks that it compiles
cd /home/user/yoru/src && cat 1_config.lua 2_shapes.lua 2_effects.lua 3_core.lua 4_carrier.lua 5_body.lua 6_cloth.lua ${MOVES:-7_world.lua 8_moves.lua 8b_second.lua 8c_second_moves.lua} 9_main.lua > ${OUT:-../yoru.lua}
cd /tmp/claude-0/s/411227670288/scratchpad && ./venv/bin/python -I hh/compile.py ${OUT:-/home/user/yoru/yoru.lua}
