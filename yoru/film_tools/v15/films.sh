#!/bin/bash
# films the scenes with a script, four at a time: films.sh <script> <scene> ...
cd /tmp/claude-0/s/411227670288/scratchpad; export CHIP=$1; shift
printf '%s\n' "$@" | xargs -P 4 -I{} sh -c 'timeout 110 ./venv/bin/python -I yoru/film_sim.py {} > yoru/p15/f_{}.txt 2>&1; echo "{}: $(tail -1 yoru/p15/f_{}.txt | cut -c1-230)"'
