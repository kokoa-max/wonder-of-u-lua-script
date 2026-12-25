#!/bin/bash
# films several ways to die at once: films.sh <tag> <how> <how> ...
cd /tmp/claude-0/s/411227670288/scratchpad; T=$1; shift
for h in "$@"; do (cd /tmp/claude-0/s/411227670288/scratchpad; CHIP=${CHIP:-/home/user/yoru/yoru.lua} timeout 110 ./venv/bin/python -I yoru/v27/film27.py ${T}_$h $h ${SEC:-4.6} 2>&1 | tail -2 | cut -c1-420) & done; wait
