#!/bin/bash
# the landing with four values of a setting, four at once: land4.sh <NAME> <v1> <v2> <v3> <v4>
cd /tmp/claude-0/s/411227670288/scratchpad; N=$1; shift
for l in "$@"; do (cd /tmp/claude-0/s/411227670288/scratchpad; sed "s/ $N = [0-9.]*\([,} ]\)/ $N = $l\1/" /home/user/yoru/yoru.lua > yoru/p6/try_$l.lua; CHIP=$PWD/yoru/p6/try_$l.lua SHOW=yoru/p6/land_$l.png timeout 60 ./venv/bin/python -I yoru/p6/land.py 2>&1 | tail -1 | cut -c1-260 | sed "s/^/$N $l: /") & done; wait
