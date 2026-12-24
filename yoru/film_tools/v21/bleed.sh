#!/bin/bash
# all cases of t_bleed.py, four at a time: bleed.sh [chip]
cd /tmp/claude-0/s/411227670288/scratchpad; export CHIP=${1:-/home/user/yoru/yoru.lua}; O=yoru/v21/out; mkdir -p $O
printf '%s\n' clock walk run moves white last die first wake life auto dodge "off|DRAIN=0" "off|DRAIN_EVERY=0" "off|DRAIN=nil" "off|DRAIN_EVERY=nil" | xargs -P 4 -I{} bash -c 'IFS="|" read -r c h <<< "{}"; cd /tmp/claude-0/s/411227670288/scratchpad; CASE=$c HOW=$h timeout 110 ./venv/bin/python -I yoru/v21/t_bleed.py > "yoru/v21/out/$c$h.txt" 2>&1'
for f in $O/*.txt; do tail -12 "$f" | grep -E "FAIL|ok  |checks|Error|errors|white cut" | cut -c1-240; done
