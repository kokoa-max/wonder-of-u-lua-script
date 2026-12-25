#!/bin/bash
# films scenes of the showcase four at a time: film.sh <scene>...
cd /tmp/claude-0/s/411227670288/scratchpad; export CHIP=${CHIP:-/home/user/yoru/yoru.lua} KEEPS=1 RUB=14; mkdir -p yoru/show/out
printf '%s\n' "$@" | xargs -P 4 -I{} sh -c 'timeout 170 ./venv/bin/python -I yoru/show/show_sim.py {} > yoru/show/out/{}.txt 2>&1; tail -1 yoru/show/out/{}.txt | cut -c1-260'
