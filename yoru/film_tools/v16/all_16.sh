#!/bin/bash
# what is new in version 16: stick and hops, things in the white cut, the last attack, stopping when hurt, the dark screen
cd /tmp/claude-0/s/411227670288/scratchpad; export CHIP=$PWD/yoru/p9/final9.lua; O=yoru/v16/out; mkdir -p $O; rm -f $O/*.txt
for c in act fingers none; do (CASE=$c timeout 100 ./venv/bin/python -I yoru/v16/t_letgo.py > $O/letgo_$c.txt 2>&1) & done; (timeout 100 ./venv/bin/python -I yoru/y2/t_stick.py > $O/stick.txt 2>&1) & wait
for c in corners middle none; do (BOUNDS=$c timeout 100 ./venv/bin/python -I yoru/v16/t_things.py > $O/things_$c.txt 2>&1) & done; (CASE=walk timeout 100 ./venv/bin/python -I yoru/v16/t_stop.py > $O/stop_walk.txt 2>&1) & wait
for c in run push fire moves; do (CASE=$c timeout 100 ./venv/bin/python -I yoru/v16/t_stop.py > $O/stop_$c.txt 2>&1) & done; wait
for c in "far b4" "far b10" "zooms b9" "moves b8"; do set -- $c; (CASE=$1 EL=$2 timeout 100 ./venv/bin/python -I yoru/v16/t_night.py > $O/night_$1_$2.txt 2>&1) & done; wait
yoru/v16/last_all.sh $CHIP > $O/last.txt
grep -hE "checks," $O/*.txt | sed -E 's/ \| calls a picture: mean/ | calls/' | cut -c1-150; echo "failed: $(grep -hE 'FAIL|Traceback|Error' $O/*.txt | cut -c1-200)"
