#!/bin/bash
cd /tmp/claude-0/s/411227670288/scratchpad
printf '%s\n' "stand walk" "run jump" "slash dash" "draw storm" "stand2 walk2 slash2" "dash2 draw2" "storm2 white" "down wake hurt2" | xargs -P 4 -I{} sh -c 'timeout 100 ./venv/bin/python -I yoru/p8/thighs.py {} 2>&1 | tail -3 | cut -c1-260'
