#!/bin/bash
# the trousers that show while he moves, steered with the real joystick, both ways: naked_all.sh <chip.lua> [parts]   (SIDES="1 -1")
cd /tmp/claude-0/s/411227670288/scratchpad; CH=$1; shift; P=${@:-walk run mid jump turn sword}; n=0
for s in ${SIDES:-1 -1}; do for p in $P; do (SIDE=$s CHIP=$CH PART=$p timeout 110 ./venv/bin/python -I yoru/t_naked.py 2>&1 | tail -1 | cut -c1-420) & n=$((n+1)); [ $((n % 4)) = 0 ] && wait; done; done; wait
