#!/bin/bash
# everything borrowed goes back, in nine situations (about 90 s): lent_all.sh <chip>
export CHIP=${1:-/home/user/yoru/yoru.lua}; cd /tmp/claude-0/s/411227670288/scratchpad
for g in "done last twice" "near face flash" "black white back"; do for c in $g; do (CASE=$c timeout 110 ./venv/bin/python -I yoru/v18/t_lent.py > yoru/v18/tl_$c.txt 2>&1) & done; wait; done 2>/dev/null
for c in done last twice near face flash black white back; do echo "== $c"; grep -E "FAIL|LENT|Error|\[error" yoru/v18/tl_$c.txt | cut -c1-330; done
