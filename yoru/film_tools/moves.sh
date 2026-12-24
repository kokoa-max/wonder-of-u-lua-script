#!/bin/bash
# films the named moves, four at a time: moves.sh slash dash ...
cd /tmp/claude-0/s/411227670288/scratchpad
i=0
for p in "$@"; do (PART=$p timeout 110 ./venv/bin/python -I yoru/t_moves.py > yoru/o_$p.txt 2>&1) & i=$((i+1)); [ $((i % 4)) = 0 ] && wait; done; wait
for p in "$@"; do echo "== $p"; tail -${LINES_:-8} yoru/o_$p.txt | cut -c1-330; done
